# CloudOps Core — Enterprise Microservices Platform

[![CI/CD Pipeline](https://img.shields.io/badge/CI%2FCD-GitHub%20Actions%20%7C%20OIDC-blue?logo=github-actions)](https://github.com/shadmaann/Devops-assignment-)
[![GitOps](https://img.shields.io/badge/GitOps-Argo%20CD-orange?logo=argo)](https://github.com/shadmaann/Devops-assignment-)
[![Kubernetes](https://img.shields.io/badge/Kubernetes-AWS%20EKS%20v1.28-326ce5?logo=kubernetes)](https://github.com/shadmaann/Devops-assignment-)
[![IaC](https://img.shields.io/badge/IaC-Terraform%20v1.5+-7b42bc?logo=terraform)](https://github.com/shadmaann/Devops-assignment-)
[![Security](https://img.shields.io/badge/DevSecOps-Trivy%20%7C%20Checkov%20%7C%20CodeQL-green?logo=security)](https://github.com/shadmaann/Devops-assignment-)
[![Observability](https://img.shields.io/badge/Observability-Prometheus%20%7C%20Grafana%20%7C%20ELK-F46800?logo=prometheus)](https://github.com/shadmaann/Devops-assignment-)
[![License](https://img.shields.io/badge/License-MIT-brightgreen.svg)](LICENSE)

**CloudOps Core** is an enterprise-grade, multi-tier cloud and microservices platform engineered to mirror tier-1 financial and SaaS production environments. Built with **AWS EKS**, **Terraform (IaC)**, **Docker**, **GitHub Actions (CI)**, **Argo CD (GitOps CD)**, **Prometheus/Grafana**, and **Fluent Bit / ELK**, this platform delivers **99.95% availability**, **zero-downtime rolling releases**, and **strict zero-trust security**.

---

## 1. High-Level Architecture

```mermaid
flowchart TD
    subgraph VCS_and_CI ["1. Source Control & DevSecOps CI (GitHub Actions)"]
        DEV["Developer Workstation"] -->|git push / PR| GH["GitHub Repository"]
        GH --> LINT["Code Quality & Unit Tests"]
        LINT --> SAST["CodeQL & Checkov IaC Security"]
        SAST --> DOCKER_BUILD["Docker Multi-Stage Build"]
        DOCKER_BUILD --> TRIVY["Trivy CVE Image Vulnerability Scan"]
        TRIVY --> OIDC["AWS STS OIDC Auth (Zero Static Keys)"]
        OIDC --> ECR_PUSH["Publish Tagged Images to AWS ECR"]
    end

    subgraph GitOps_Engine ["2. Declarative GitOps CD (Argo CD)"]
        ECR_PUSH --> ARGO["Argo CD Controller (In-Cluster)"]
        ARGO <==>|Continuous Reconciliation & Self-Healing| K8S_CLUSTER["AWS EKS Kubernetes Cluster (v1.28)"]
    end

    subgraph AWS_Cloud_Infra ["3. Multi-AZ AWS Infrastructure (Terraform)"]
        subgraph VPC ["AWS VPC: 10.0.0.0/16 (3 Availability Zones)"]
            ALB["AWS Application Load Balancer (ACM TLS)"]
            NAT["NAT Gateways (Private Egress)"]
            
            subgraph EKS_Nodes ["Private Application Subnets"]
                FE["Frontend Pods (React + Nginx)"]
                BE["Backend Pods (Node.js API)"]
            end
            
            subgraph Isolated_DB ["Isolated Database Subnets"]
                RDS[("AWS RDS PostgreSQL Multi-AZ (KMS Encrypted)")]
            end
        end
    end

    subgraph Observability_and_Logging ["4. Full-Stack SRE Telemetry"]
        BE -->|/metrics| PROM["Prometheus Operator"]
        PROM --> GRAF["Grafana Dashboards"]
        PROM --> ALERTMGR["Alertmanager (P1/P2 Routing)"]
        BE -->|Structured JSON Logs| FLUENT["Fluent Bit (DaemonSet)"]
        FLUENT --> ES["Elasticsearch Cluster"]
        ES --> KIBANA["Kibana Visual Analytics"]
    end

    %% Routing
    CLIENT(("External Client / Browser")) -->|HTTPS :443| ALB
    ALB ==>|Direct IP Ingress| FE & BE
    BE ===|Port 5432 Private| RDS
```

---

## 2. Complete Technology Stack Matrix

| Domain | Technology | Production Role |
| :--- | :--- | :--- |
| **Frontend Application** | React 18 + Nginx Alpine | Modern UI dashboard served via high-performance Nginx with Gzip & CSP headers. |
| **Backend Microservice** | Node.js (Express.js) | RESTful API with structured JSON logging, Prometheus metrics, and graceful shutdown. |
| **Database** | PostgreSQL 15 (AWS RDS) | High-availability relational database with Multi-AZ synchronous replication & KMS encryption. |
| **Infrastructure as Code** | Terraform v1.5+ | Modular IaC with S3 remote state, DynamoDB locking, and multi-environment variables. |
| **Containerization** | Docker | Multi-stage builds, non-root users (`UID 10001`), minimal base images (<25MB). |
| **Container Orchestration** | Kubernetes / AWS EKS v1.28 | Managed Node Groups, Pod Anti-Affinity, HPA Autoscaling, and Pod Disruption Budgets (PDB). |
| **Package Management** | Helm 3 | Parameterized templates with environment overrides (`values-dev.yaml`, `values-prod.yaml`). |
| **CI Automation** | GitHub Actions | Automated linting, testing, Trivy container scanning, and credential-less AWS OIDC auth. |
| **CD / GitOps Engine** | Argo CD | Declarative GitOps deployment with automated drift detection and self-healing. |
| **Metrics & Alerts** | Prometheus & Grafana | Time-series scraping, PromQL queries, SLO tracking, and Alertmanager routing. |
| **Centralized Logging** | Fluent Bit + Elasticsearch + Kibana | DaemonSet log shipper (<20MB RAM) collecting structured JSON logs with trace correlation. |
| **Configuration Mgmt** | Ansible | Idempotent server hardening, SSH security, UFW firewall, and fail2ban automation. |
| **SRE Automation** | Python (Boto3) & Bash | FinOps cloud cost optimization, pod crash analyzers, and synthetic load testing. |

---

## 3. Project Directory Layout

```
devops-production-platform/
│
├── application/                        # Full-stack application source code
│   ├── frontend/                       # React 18 SPA + production Nginx configuration
│   └── backend/                        # Node.js API with Prometheus metrics & PostgreSQL pooling
│
├── terraform/                          # Modular Infrastructure as Code
│   ├── modules/                        # Reusable modules (vpc, security-groups, iam, ecr, eks, rds)
│   └── environments/                   # Environment overrides (dev, prod)
│
├── kubernetes/                         # Native Kubernetes YAML manifests
│   ├── base/                           # Namespace, ServiceAccounts, ResourceQuotas, NetworkPolicies
│   ├── backend/                        # Deployment, Service, HPA, PDB, ConfigMap, Secret
│   └── frontend/                       # Deployment, Service, HPA, AWS ALB Ingress
│
├── helm/                               # Parameterized Helm 3 Charts
│   └── application/                    # Chart.yaml, values.yaml, values-dev.yaml, values-prod.yaml
│
├── argocd/                             # Declarative GitOps continuous delivery
│   ├── appproject.yaml                 # Multi-tenancy project isolation
│   ├── application-dev.yaml            # Dev auto-sync Application CRD
│   └── application-prod.yaml           # Prod Application CRD with sync waves
│
├── monitoring/                         # Full observability stack
│   ├── prometheus/                     # kube-prometheus-stack values, ServiceMonitors, AlertRules
│   └── grafana/dashboards/             # Production application RED dashboard JSON
│
├── logging/                            # Centralized log aggregation
│   ├── fluent-bit/                     # Fluent Bit DaemonSet, Parsers & Kubernetes filter
│   └── elasticsearch/                  # Elasticsearch StatefulSet & Kibana Dashboard
│
├── security/                           # DevSecOps configurations
│   ├── trivy/                          # Container CVE scanning rules & whitelist
│   ├── checkov/                        # IaC static compliance rules
│   ├── tflint/                         # Terraform linting ruleset
│   └── policies/                       # Kubernetes Pod Security Standards (Restricted)
│
├── ansible/                            # Configuration management & OS hardening
│   ├── roles/                          # common, security_hardening, docker
│   └── playbooks/                      # site.yaml master orchestration
│
├── scripts/                            # Production operations & maintenance automation
├── python/                             # Python SRE, FinOps, and load simulation tools
├── docs/                               # Architecture, SRE, BCDR & Troubleshooting docs
│   ├── architecture/                   # ARCHITECTURE.md, NETWORKING.md
│   ├── sre/                            # SLO.md, ERROR-BUDGET.md, INCIDENT-RESPONSE.md, RUNBOOKS.md
│   ├── disaster-recovery/              # DR-PLAN.md
│   └── troubleshooting/                # PRODUCTION-INCIDENTS-MASTERCLASS.md (20 Outages)
│
├── docker-compose.yml                  # 1-command local development environment
├── Jenkinsfile                         # Declarative multi-stage Jenkins pipeline
├── Makefile                            # Developer shortcut commands
└── .gitignore                          # Zero-secret leakage protections
```

---

## 4. Quick Start: Local Development with Docker Compose

Run the complete multi-tier platform locally with a single command:

```bash
# 1. Clone the repository
git clone https://github.com/shadmaann/Devops-assignment-.git
cd devops-production-platform

# 2. Build and start containers in the background
make docker-build
make docker-up

# 3. Verify health status
docker compose ps
```

* **Frontend Dashboard:** [http://localhost](http://localhost) (or [http://localhost:3000](http://localhost:3000))
* **Backend API & Probes:** [http://localhost:5000/health](http://localhost:5000/health) & [http://localhost:5000/ready](http://localhost:5000/ready)
* **Prometheus Telemetry:** [http://localhost:5000/metrics](http://localhost:5000/metrics)

---

## 5. Provisioning AWS Production Infrastructure (Terraform)

```bash
# 1. Initialize Terraform
make terraform-init

# 2. Preview execution plan (Dev environment)
make terraform-plan ENV=dev

# 3. Apply infrastructure (Provisions VPC, EKS, RDS, IAM, ECR)
make terraform-apply ENV=dev
```

---

## 6. Deploying Application to Kubernetes (Helm)

```bash
# 1. Configure local kubectl context
bash scripts/configure-kubectl.sh

# 2. Deploy the application with Helm
make k8s-deploy ENV=dev

# 3. Run automated smoke tests
bash scripts/deployment-smoke-test.sh http://localhost:5000
```

---

## 7. Observability & Centralized Logging

```bash
# Deploy Prometheus Operator, Alertmanager, and Grafana
bash scripts/deploy-monitoring.sh
# Grafana Dashboard: http://localhost:3000 (User: admin / Pass: cloudops_grafana_secure_pass_123)

# Deploy Elasticsearch, Kibana, and Fluent Bit DaemonSet
bash scripts/deploy-logging.sh
# Kibana Logs: http://localhost:5601
```

---

## 8. SRE Operations & Production Runbooks

* **Service Level Objectives (SLOs):** [docs/sre/SLO.md](file:///c:/Users/Shadmaan%20khan/OneDrive/Desktop/DevOps/docs/sre/SLO.md)
* **Error Budget & Release Freeze Policy:** [docs/sre/ERROR-BUDGET.md](file:///c:/Users/Shadmaan%20khan/OneDrive/Desktop/DevOps/docs/sre/ERROR-BUDGET.md)
* **Incident Response Matrix:** [docs/sre/INCIDENT-RESPONSE.md](file:///c:/Users/Shadmaan%20khan/OneDrive/Desktop/DevOps/docs/sre/INCIDENT-RESPONSE.md)
* **Production Runbooks:** [docs/sre/RUNBOOKS.md](file:///c:/Users/Shadmaan%20khan/OneDrive/Desktop/DevOps/docs/sre/RUNBOOKS.md)
* **Disaster Recovery Plan (RPO/RTO):** [docs/disaster-recovery/DR-PLAN.md](file:///c:/Users/Shadmaan%20khan/OneDrive/Desktop/DevOps/docs/disaster-recovery/DR-PLAN.md)
* **20 Real-World Incident Masterclass:** [docs/troubleshooting/PRODUCTION-INCIDENTS-MASTERCLASS.md](file:///c:/Users/Shadmaan%20khan/OneDrive/Desktop/DevOps/docs/troubleshooting/PRODUCTION-INCIDENTS-MASTERCLASS.md)

---

## 9. FinOps Cost Optimization & Teardown

To avoid unnecessary AWS cloud charges after testing:

```bash
# 1. Run Python FinOps cost optimizer to detect unattached resources
python python/aws_cost_optimizer.py

# 2. Destroy all cloud resources cleanly
make terraform-destroy ENV=dev
```

---

## 10. Makefile Shortcut Reference

| Command | Description |
| :--- | :--- |
| `make setup` | Installs local Node.js and Python dependencies. |
| `make test` | Runs unit and integration test suites. |
| `make lint` | Validates Terraform formatting and Helm templates. |
| `make docker-up` | Starts local Docker Compose multi-tier stack. |
| `make docker-down` | Stops and removes local Docker containers. |
| `make terraform-plan` | Runs Terraform execution plan for target environment (`ENV=dev`/`ENV=prod`). |
| `make terraform-apply` | Provisions or updates AWS cloud infrastructure. |
| `make terraform-destroy` | Completely destroys cloud resources to prevent costs. |
| `make k8s-deploy` | Deploys application release via Helm with environment values. |
| `make security-scan` | Runs comprehensive DevSecOps security audit (Trivy, Checkov, Kubeconform). |
| `make clean` | Cleans temporary logs, build caches, and test reports. |

---

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
