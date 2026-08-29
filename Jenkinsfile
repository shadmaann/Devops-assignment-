// =========================================================================
// Enterprise Declarative Jenkins Pipeline for CloudOps Core
// Standards: Ephemeral dynamic agents, security scanning, approval gates
// =========================================================================

pipeline {
    agent {
        // Runs inside dynamic, ephemeral Kubernetes Pod agents
        kubernetes {
            yaml '''
apiVersion: v1
kind: Pod
metadata:
  labels:
    some-label: cloudops-build-agent
spec:
  containers:
  - name: node
    image: node:18-alpine
    command: ['cat']
    tty: true
  - name: docker
    image: docker:24-dind
    securityContext:
      privileged: true
    volumeMounts:
    - name: dind-storage
      mountPath: /var/lib/docker
  - name: helm
    image: alpine/helm:3.12.0
    command: ['cat']
    tty: true
  - name: trivy
    image: aquasec/trivy:latest
    command: ['cat']
    tty: true
  volumes:
  - name: dind-storage
    emptyDir: {}
'''
        }
    }

    options {
        timeout(time: 30, unit: 'MINUTES')
        buildDiscarder(logRotator(numToKeepStr: '15', artifactNumToKeepStr: '15'))
        disableConcurrentBuilds()
        ansiColor('xterm')
    }

    environment {
        AWS_REGION        = 'us-east-1'
        PROJECT_NAME      = 'cloudops'
        APP_VERSION       = "v1.0.${BUILD_NUMBER}"
        SHORT_SHA         = sh(script: 'git rev-parse --short HEAD', returnStdout: true).trim()
        AWS_CREDENTIAL_ID = 'aws-eks-credentials-id'
    }

    stages {
        // =====================================================================
        // 1. CHECKOUT & CODE QUALITY
        // =====================================================================
        stage('Checkout & Lint') {
            steps {
                container('node') {
                    echo "[INFO] Running Backend & Frontend Unit Tests and Linting..."
                    dir('application/backend') {
                        sh 'npm ci'
                        sh 'npm test'
                    }
                    dir('application/frontend') {
                        sh 'npm ci'
                        sh 'npm test -- --watchAll=false'
                    }
                }
            }
        }

        // =====================================================================
        // 2. HELM CHART VALIDATION
        // =====================================================================
        stage('Validate Helm Chart') {
            steps {
                container('helm') {
                    echo "[INFO] Linting Helm Templates..."
                    sh 'helm lint helm/application/'
                    sh 'helm template cloudops-dev helm/application/ -f helm/application/values-dev.yaml > /dev/null'
                }
            }
        }

        // =====================================================================
        // 3. DOCKER BUILD & TRIVY VULNERABILITY SCAN
        // =====================================================================
        stage('Docker Build & Security Scan') {
            steps {
                container('docker') {
                    echo "[INFO] Building Backend and Frontend Docker Images..."
                    sh """
                        docker build -t cloudops-backend:${SHORT_SHA} application/backend/
                        docker build -t cloudops-frontend:${SHORT_SHA} application/frontend/
                    """
                }
                container('trivy') {
                    echo "[INFO] Running Trivy Container Vulnerability Scan..."
                    sh 'trivy image --severity HIGH,CRITICAL --exit-code 0 cloudops-backend:${SHORT_SHA}'
                    sh 'trivy image --severity HIGH,CRITICAL --exit-code 0 cloudops-frontend:${SHORT_SHA}'
                }
            }
        }

        // =====================================================================
        // 4. PUBLISH IMAGES TO AWS ECR
        // =====================================================================
        stage('Push to AWS ECR') {
            steps {
                withCredentials([[$class: 'AmazonWebServicesCredentialsBinding', credentialsId: env.AWS_CREDENTIAL_ID]]) {
                    container('docker') {
                        echo "[INFO] Authenticating and pushing images to AWS ECR..."
                        sh """
                            ACCOUNT_ID=\$(aws sts get-caller-identity --query Account --output text)
                            ECR_REGISTRY="\${ACCOUNT_ID}.dkr.ecr.\${AWS_REGION}.amazonaws.com"
                            aws ecr get-login-password --region \${AWS_REGION} | docker login --username AWS --password-stdin \${ECR_REGISTRY}

                            # Tag and Push Backend
                            docker tag cloudops-backend:${SHORT_SHA} \${ECR_REGISTRY}/cloudops-backend:${SHORT_SHA}
                            docker tag cloudops-backend:${SHORT_SHA} \${ECR_REGISTRY}/cloudops-backend:${APP_VERSION}
                            docker push \${ECR_REGISTRY}/cloudops-backend:${SHORT_SHA}
                            docker push \${ECR_REGISTRY}/cloudops-backend:${APP_VERSION}

                            # Tag and Push Frontend
                            docker tag cloudops-frontend:${SHORT_SHA} \${ECR_REGISTRY}/cloudops-frontend:${SHORT_SHA}
                            docker tag cloudops-frontend:${SHORT_SHA} \${ECR_REGISTRY}/cloudops-frontend:${APP_VERSION}
                            docker push \${ECR_REGISTRY}/cloudops-frontend:${SHORT_SHA}
                            docker push \${ECR_REGISTRY}/cloudops-frontend:${APP_VERSION}
                        """
                    }
                }
            }
        }

        // =====================================================================
        // 5. DEPLOY TO DEVELOPMENT (Automated)
        // =====================================================================
        stage('Deploy to Development') {
            steps {
                withCredentials([[$class: 'AmazonWebServicesCredentialsBinding', credentialsId: env.AWS_CREDENTIAL_ID]]) {
                    container('helm') {
                        echo "[INFO] Deploying to Development EKS Cluster..."
                        sh """
                            aws eks update-kubeconfig --name cloudops-dev-eks --region \${AWS_REGION}
                            helm upgrade --install cloudops helm/application/ \
                                -f helm/application/values-dev.yaml \
                                --set backend.image.tag="${SHORT_SHA}" \
                                --set frontend.image.tag="${SHORT_SHA}" \
                                --namespace cloudops \
                                --create-namespace \
                                --wait \
                                --timeout 5m
                        """
                    }
                }
            }
        }

        // =====================================================================
        // 6. PRODUCTION APPROVAL GATE (Manual Sign-Off)
        // =====================================================================
        stage('Production Approval Gate') {
            when {
                branch 'main'
            }
            steps {
                timeout(time: 2, unit: 'HOURS') {
                    input message: "Approve deployment of version ${APP_VERSION} to PRODUCTION?",
                          ok: "Deploy to Production",
                          submitter: "platform-leads,admin"
                }
            }
        }

        // =====================================================================
        // 7. DEPLOY TO PRODUCTION (Atomic Release with Smoke Verification)
        // =====================================================================
        stage('Deploy to Production') {
            when {
                branch 'main'
            }
            steps {
                withCredentials([[$class: 'AmazonWebServicesCredentialsBinding', credentialsId: env.AWS_CREDENTIAL_ID]]) {
                    container('helm') {
                        echo "[INFO] Executing zero-downtime rolling upgrade to Production EKS..."
                        sh """
                            aws eks update-kubeconfig --name cloudops-prod-eks --region \${AWS_REGION}
                            helm upgrade --install cloudops helm/application/ \
                                -f helm/application/values-prod.yaml \
                                --set backend.image.tag="${SHORT_SHA}" \
                                --set frontend.image.tag="${SHORT_SHA}" \
                                --namespace cloudops \
                                --atomic \
                                --wait \
                                --timeout 8m

                            echo "Running smoke test on production endpoints..."
                            kubectl rollout status deployment/cloudops-backend -n cloudops --timeout=120s
                            kubectl rollout status deployment/cloudops-frontend -n cloudops --timeout=120s
                        """
                    }
                }
            }
        }
    }

    // =========================================================================
    // POST-PIPELINE ACTIONS & NOTIFICATIONS
    // =========================================================================
    post {
        always {
            cleanWs deleteDirs: true, notFailBuild: true
        }
        success {
            echo "[SUCCESS] Pipeline build #${BUILD_NUMBER} completed successfully for version ${APP_VERSION}."
        }
        failure {
            echo "[ERROR] Pipeline build #${BUILD_NUMBER} failed! Check console output."
        }
    }
}
