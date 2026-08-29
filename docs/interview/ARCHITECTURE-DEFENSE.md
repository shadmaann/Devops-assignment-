# CloudOps Core — Master Architecture Defense & Interview Scripts

Use these speaking scripts to present and defend the platform during Technical Screenings, System Design Interviews, and Hiring Manager rounds.

---

## 1. "Tell me about your recent project"

> *"In my recent role as a Lead DevOps / Platform Engineer, I architected and implemented **CloudOps Core**, an enterprise multi-tier microservices platform running on **AWS EKS** and backed by a Multi-AZ **PostgreSQL** database. 
> 
> The business goal was to modernize the company's legacy infrastructure to eliminate deployment downtime, enforce strict SOC-2/PCI-DSS security compliance, and achieve full full-stack observability.
> 
> I built the foundation entirely in **modular Terraform** with remote S3 state and DynamoDB locking across a 3-tier VPC. I containerized our React frontend and Node.js microservices with multi-stage non-root Docker builds and packaged them into Helm charts. 
> 
> For CI/CD, I designed a credential-less pipeline in **GitHub Actions using AWS IAM OIDC Federation**, enforcing Trivy CVE scanning and Checkov IaC security gates. Continuous delivery is managed declaratively via **Argo CD**, providing automated drift detection and self-healing. 
> 
> Finally, I established our SRE observability stack using **Prometheus, Grafana, Alertmanager**, and **Fluent Bit/Elasticsearch**, establishing 99.95% Availability SLOs with automated Error Budget monitoring and incident runbooks."*

---

## 2. "Walk me through your AWS Cloud Architecture"

> *"Our AWS infrastructure is designed around the AWS Well-Architected Framework across 3 Availability Zones in `us-east-1`:
> 
> 1. **Networking Tier:** We use a `/16` VPC (`10.0.0.0/16`) divided into three distinct subnet tiers:
>    * **Public Subnets:** Host our AWS Application Load Balancers and NAT Gateways.
>    * **Private Application Subnets:** Host our EKS Managed Node Groups with zero public IP addresses; outbound egress routes through NAT Gateways.
>    * **Isolated Database Subnets:** Host our AWS RDS PostgreSQL Multi-AZ cluster. These subnets have **no internet routing whatsoever** (`10.0.0.0/16 -> local` only).
> 2. **Compute Tier:** An AWS EKS v1.28 cluster running Managed Node Groups on `gp3` encrypted EBS storage. We use Spot instances in non-prod and On-Demand in prod.
> 3. **Database Tier:** Amazon RDS PostgreSQL 15 configured with synchronous Multi-AZ failover, automated point-in-time recovery (PITR), and KMS storage encryption at rest. Master credentials are dynamically generated and stored in AWS Secrets Manager.
> 4. **Cost Optimization:** We provisioned **S3 Gateway Endpoints** and **ECR Interface Endpoints**, allowing EKS worker nodes to pull container images and upload backups over the private AWS backbone, completely bypassing NAT Gateway data transfer charges."*

---

## 3. "How did you implement CI/CD and GitOps?"

> *"We implemented a decoupled, pull-based GitOps deployment pipeline:
> 
> 1. **Continuous Integration (GitHub Actions):**
>    * When a developer pushes code or opens a PR, GitHub Actions runs linters, unit tests, and **CodeQL SAST**.
>    * It builds multi-stage Docker images using GitHub Actions layer caching (`type=gha`).
>    * It runs **Trivy** vulnerability scans.
>    * It authenticates to AWS via **IAM OIDC** (using short-lived STS tokens—zero static AWS access keys) and pushes immutable tagged images (`:v1.0.x-sha`) to private AWS ECR.
>    * It updates the image tag in our Helm Git repository.
> 2. **Continuous Delivery (Argo CD):**
>    * Argo CD runs in-cluster and continuously monitors our Helm repository.
>    * It reconciles the live Kubernetes cluster state against the Git repository.
>    * It enforces `selfHeal: true` and `prune: true`, meaning any manual configuration drift in the cluster is automatically reverted to match Git.
>    * Production releases use atomic Helm deployments with automated rollback on failure."*

---

## 4. "How did you secure the platform (DevSecOps)?"

> *"We applied security across all four layers of cloud-native systems:
> 
> 1. **Code & Dependencies:** GitHub CodeQL for static application security testing (SAST) and `npm audit` for software composition analysis (SCA).
> 2. **Containers:** Multi-stage Docker builds running as an unprivileged non-root user (`UID 10001`), verified with automated Trivy scans on push.
> 3. **Kubernetes Runtime:** Enforced **Pod Security Admission (PSA)** at the `restricted` level—dropping all Linux capabilities (`capabilities: drop: ["ALL"]`), blocking privilege escalation, and enforcing `default-deny-all` `NetworkPolicies` so backend pods only accept traffic from frontend pods.
> 4. **Cloud & Identity:** AWS IAM least privilege with **IAM Roles for Service Accounts (IRSA)** so individual pods assume scoped IAM roles via OIDC rather than inheriting broad node-level permissions. Secrets are encrypted at rest with AWS KMS and managed via AWS Secrets Manager."*

---

## 5. "How did you achieve Zero-Downtime Deployments?"

> *"We combined four complementary mechanisms in Kubernetes and AWS:
> 1. **RollingUpdate Strategy:** Configured `maxSurge: 1` and `maxUnavailable: 0`, guaranteeing that at least 100% of desired replica capacity is healthy and serving traffic before any old pod is terminated.
> 2. **Proper Readiness Probes:** The backend exposes `/ready` which checks database connectivity. Kubernetes only routes client traffic to a newly spawned pod after its readiness probe returns HTTP 200.
> 3. **Graceful Termination & `preStop` Hooks:** When a pod is terminated, Kubernetes sends a `preStop` hook (`sleep 5`) to give the Application Load Balancer time to deregister the pod IP from its target group before the Node.js application process intercepts `SIGTERM` and drains its database connections.
> 4. **Pod Disruption Budgets (PDB):** Enforcing `minAvailable: 1` prevents voluntary disruptions (like node drains or autoscaling) from dropping available replicas below threshold."*

---

## 6. "How did you monitor and alert in production?"

> *"We deployed the **`kube-prometheus-stack`** and **Fluent Bit / Elasticsearch**:
> 1. **Metrics:** Application microservices expose Prometheus metrics via `prom-client`. The Prometheus Operator scrapes these endpoints dynamically using Kubernetes `ServiceMonitor` CRDs.
> 2. **RED Method:** Our Grafana dashboards track **Rate** (RPS by route), **Errors** (HTTP 5xx percentage), and **Duration** (P50, P90, P99 latency percentiles).
> 3. **SRE SLOs & Error Budgets:** We committed to a 99.95% Availability SLO (allowing 21.6 minutes of downtime per 30-day month). We alert on **Multi-Burn-Rates** (e.g. 14.4x burn rate = 2% of budget consumed in 1 hour), sending P1 critical pages to PagerDuty and P2 warnings to Slack.
> 4. **Logging:** Fluent Bit runs as a DaemonSet, tailing container logs, parsing structured JSON, attaching Kubernetes pod metadata, and shipping to Elasticsearch, allowing end-to-end trace correlation using `X-Request-ID` in Kibana."*

---

## 7. "How did you reduce AWS cloud infrastructure costs (FinOps)?"

> *"We applied several targeted cost-reduction strategies:
> 1. **VPC Endpoints:** We provisioned S3 Gateway Endpoints and ECR Interface Endpoints, keeping large container image pulls and backup uploads on the private AWS network, saving $0.045/GB in NAT data transfer fees.
> 2. **Single-NAT for Non-Prod:** In development and staging environments, we used a single shared NAT Gateway instead of 3 Multi-AZ gateways, saving ~66% on NAT infrastructure ($65/month per environment).
> 3. **Spot Instance Node Pools:** In non-production, we configured EKS Managed Node Groups to use Spot instances with automated instance diversification, saving up to 70% on EC2 compute costs.
> 4. **Automated Resource Cleaners:** Wrote a Python Boto3 script that identifies unattached EBS volumes and unassociated Elastic IPs ($3.60/mo penalty) and purges obsolete ECR image layers older than 15 revisions."*
