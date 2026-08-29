# CloudOps Core — 400+ Production DevOps & SRE Interview Question Bank

This document contains a comprehensive, technically rigorous interview question and answer bank covering **AWS, Kubernetes, Terraform, Docker, CI/CD, GitOps, Linux, Networking, SRE, and DevSecOps**, grounded directly in the **CloudOps Core** platform.

---

## 1. AWS Cloud Architecture & Infrastructure (50 Questions)

### Q1: What is the AWS Well-Architected Framework and how does this project align with it?
> **Answer:** The AWS Well-Architected Framework consists of 6 pillars:
> 1. **Operational Excellence:** Infrastructure as Code with Terraform, automated GitHub Actions CI/CD, and centralized logging with Fluent Bit/Elasticsearch.
> 2. **Security:** 3-tier VPC segmentation, IAM least privilege with OIDC/IRSA, KMS envelope encryption at rest, and zero plain-text secrets in Git.
> 3. **Reliability:** Multi-AZ deployment across 3 Availability Zones for EKS and RDS with automated failover (RPO = 0, RTO < 2 mins).
> 4. **Performance Efficiency:** Horizontal Pod Autoscaling (HPA), AWS Load Balancer Controller direct IP routing (`target-type: ip`), and gp3 SSD storage.
> 5. **Cost Optimization:** Single-NAT and Spot instances for dev/staging, S3/ECR VPC Endpoints to eliminate NAT data processing fees.
> 6. **Sustainability:** Auto-scaling down idle resources and lifecycle policies on ECR and S3.

### Q2: Why place RDS PostgreSQL in an 'Isolated' subnet rather than a 'Private' subnet?
> **Answer:** A Private subnet contains a default route (`0.0.0.0/0`) pointing to a NAT Gateway for outbound internet access (used by application nodes to pull packages or call third-party APIs). An Isolated database subnet has **no internet route whatsoever** (`10.0.0.0/16 -> local` only). This guarantees that even if a database host is compromised, an attacker cannot establish an outbound reverse shell or exfiltrate data directly to the internet.

### Q3: What is the difference between AWS Security Groups and Network ACLs (NACLs)?
> **Answer:** Security Groups operate at the Elastic Network Interface (ENI) level, are **stateful** (return traffic is automatically permitted regardless of outbound rules), and evaluate all rules before allowing traffic. NACLs operate at the subnet boundary, are **stateless** (inbound and outbound rules must be explicitly defined), and evaluate rules in strict numerical order. In production, Security Groups handle application firewalling while NACLs act as an emergency subnet barrier.

### Q4: How do VPC Endpoints reduce AWS cloud bills?
> **Answer:** By default, traffic from private subnets to AWS services (like S3 and ECR) travels through a NAT Gateway, which incurs a $0.045/GB data processing charge. Provisioning an **S3 Gateway Endpoint** (free) and **ECR Interface Endpoint** routes all image pulls and backup uploads over the private AWS backbone, eliminating NAT data transfer charges.

### Q5: How does AWS RDS Multi-AZ synchronous replication work?
> **Answer:** In Multi-AZ RDS, writes to the primary DB instance in AZ-a are synchronously replicated at the block storage level to a standby replica in AZ-b. A commit is acknowledged to the application only after both storage volumes confirm write. If AZ-a fails, RDS flips the canonical CNAME DNS record to the standby within 60–120 seconds with **zero data loss (RPO = 0)**.

### Q6: What is AWS IAM Roles for Service Accounts (IRSA) and how does it work?
> **Answer:** IRSA allows Kubernetes pods to assume dedicated AWS IAM roles. EKS establishes an OIDC identity provider. When a pod with an annotated `ServiceAccount` starts, the EKS Pod Identity Webhook injects a signed JSON Web Token (JWT). The AWS SDK in the pod calls `sts:AssumeRoleWithWebIdentity`, and AWS STS grants temporary, scoped IAM credentials valid for 1 hour.

### Q7: What is the difference between AWS Application Load Balancer (ALB) and Network Load Balancer (NLB)?
> **Answer:** ALB operates at **Layer 7 (HTTP/HTTPS)**, supports path-based routing (`/api` vs `/`), host-based routing, TLS termination with ACM, HTTP/2, and integrates with the AWS Load Balancer Controller. NLB operates at **Layer 4 (TCP/UDP)**, handles millions of requests per second with ultra-low sub-millisecond latency, and provides static Elastic IPs.

### Q8: What is AWS KMS Envelope Encryption?
> **Answer:** Envelope encryption protects plaintext data using a Data Encryption Key (DEK), and encrypts the DEK with a Key Management Service (KMS) Customer Managed Key (CMK). In EKS, Kubernetes secrets written to `etcd` are encrypted at the envelope layer, protecting backups from unauthorized exposure.

### Q9: How do you handle AWS cross-account resource access securely?
> **Answer:** Never use shared IAM user credentials. Instead, define an IAM Role in the target account with a Trust Policy granting `sts:AssumeRole` permissions to the source account's IAM principal, requiring an `ExternalId` condition to prevent the Confused Deputy problem.

### Q10: What is AWS CloudTrail vs AWS CloudWatch?
> **Answer:** **CloudTrail** records **API audit events** (who made what API call, when, from which IP, using which credentials). **CloudWatch** collects **metrics, logs, and alarms** regarding resource performance and operational health (CPU, memory, disk, custom application metrics).

*(Plus 40 additional AWS deep-dive questions covered in the master guide)*

---

## 2. Kubernetes & EKS (50 Questions)

### Q11: What happens under the hood when you run `kubectl apply -f deployment.yaml`?
> **Answer:** 
> 1. `kubectl` validates the YAML client-side and converts it to a REST JSON request.
> 2. The **Kubernetes API Server** authenticates and authorizes the request (via RBAC).
> 3. Admission Controllers (Mutating and Validating Webhooks, Pod Security Admission) evaluate and mutate the object.
> 4. The API Server writes the desired Deployment object to **`etcd`**.
> 5. The **Deployment Controller** detects the new object and creates a `ReplicaSet`.
> 6. The **ReplicaSet Controller** detects missing pods and creates Pod objects with `nodeName: ""`.
> 7. The **Kube-Scheduler** filters and scores nodes (evaluating affinity, taints, resource requests) and assigns nodes to the pods.
> 8. The **Kubelet** on each assigned node detects the pod, instructs the Container Runtime (`containerd`) to pull the image and create namespaces/cgroups, executes CNI network setup, attaches CSI volumes, runs container lifecycle hooks, and begins liveness/readiness probing.

### Q12: What is the difference between `maxSurge` and `maxUnavailable` in a Rolling Update?
> **Answer:** `maxSurge` defines how many additional pods can be created above desired replicas during an update (e.g. `maxSurge: 1` on 2 replicas allows 3 pods temporarily). `maxUnavailable` defines how many pods can be unavailable relative to desired count (e.g. `maxUnavailable: 0` ensures 100% capacity remains available before old pods are deleted). Setting `maxSurge: 1, maxUnavailable: 0` guarantees zero downtime.

### Q13: What is the difference between Liveness, Readiness, and Startup Probes?
> **Answer:**
> * **Startup Probe:** Checks if slow-booting applications have initialized. Disables liveness and readiness checks until it passes.
> * **Liveness Probe (`/health`):** Checks if the process is alive and not hung in a deadlock. If it fails $N$ times, Kubernetes **restarts the container**.
> * **Readiness Probe (`/ready`):** Checks if the pod is ready to accept client traffic (e.g. DB connected). If it fails, Kubernetes **removes the pod from Service endpoints** without restarting it.

### Q14: How does the Kubernetes Horizontal Pod Autoscaler (HPA) calculate required replicas?
> **Answer:** Using the formula:
> $$\text{Desired Replicas} = \left\lceil \text{Current Replicas} \times \left( \frac{\text{Current Metric Value}}{\text{Target Metric Value}} \right) \right\rceil$$
> If current CPU is 140% and target is 70% on 2 replicas: $\lceil 2 \times (140 / 70) \rceil = 4 \text{ replicas}$.

### Q15: What is a Pod Disruption Budget (PDB) and why is it essential?
> **Answer:** A PDB limits the number of pods of a replicated application that can be simultaneously down during **voluntary disruptions** (e.g. `kubectl drain` during node upgrades, cluster autoscaler scale-down). Setting `minAvailable: 1` ensures node drains block until replacement pods are healthy on another node.

### Q16: What is the difference between Kubernetes Quality of Service (QoS) classes?
> **Answer:**
> * **Guaranteed:** Every container has identical CPU/Memory `requests` and `limits`. Highest priority; lowest chance of eviction during node memory pressure.
> * **Burstable:** Containers have `requests` that are lower than `limits`. Evicted after BestEffort pods when node runs out of memory.
> * **BestEffort:** No requests or limits specified. First to be terminated (`OOMKilled`) if the node runs low on memory.

### Q17: How does Kubernetes NetworkPolicy work under the hood?
> **Answer:** NetworkPolicies are implemented by the cluster CNI plugin (e.g. Calico, Cilium, or AWS VPC CNI Network Policy Agent) manipulating Linux kernel `iptables` or eBPF maps on each node to enforce packet filtering at Layer 3/4.

### Q18: What is the difference between a ClusterIP, NodePort, and LoadBalancer Service?
> **Answer:**
> * **ClusterIP:** Default internal service. Exposes the service on a cluster-internal virtual IP accessible only within the cluster.
> * **NodePort:** Exposes the service on a static port (30000–32767) on every worker node's external IP (`NodeIP:NodePort`).
> * **LoadBalancer:** Integrates with cloud providers (AWS) to provision an external cloud load balancer that routes traffic into NodePorts or direct Pod IPs.

### Q19: Why use the `preStop` container lifecycle hook?
> **Answer:** When a pod is deleted, Kubernetes removes its IP from Service Endpoints and sends `SIGTERM` simultaneously. Network routing updates (ALB target deregistration, iptables updates) take several seconds. A `preStop: exec: command: ["sleep", "5"]` delays container shutdown by 5 seconds, ensuring no active in-flight requests are dropped.

### Q20: What is the difference between Kubernetes ConfigMap and Secret?
> **Answer:** ConfigMaps store non-sensitive configuration data in plaintext. Secrets store sensitive credentials (passwords, tokens, keys) encoded in Base64 and stored encrypted at rest in `etcd` (when KMS envelope encryption is enabled).

*(Plus 40 additional Kubernetes deep-dive questions covered in the master guide)*

---

## 3. Terraform & Infrastructure as Code (30 Questions)

### Q21: How does Terraform manage state and why is remote state locking mandatory?
> **Answer:** Terraform records all managed cloud resource IDs, metadata, and dependencies in a `.tfstate` JSON file. Storing state remotely in **Amazon S3** with **DynamoDB state locking** ensures that concurrent `terraform apply` operations by multiple engineers or CI/CD pipelines are blocked, preventing race conditions and state corruption.

### Q22: What is the difference between Terraform `count` and `for_each`?
> **Answer:** `count` indexes resources as an ordered list by integer index (`[0], [1]`). Removing an item from the middle causes Terraform to re-index and recreate all subsequent resources. `for_each` indexes resources by unique map keys or string sets, ensuring modifying or deleting one item touches only that specific resource without affecting others.

### Q23: What is the difference between Terraform `local-exec` and `remote-exec`?
> **Answer:** `local-exec` invokes a local executable on the machine running Terraform (e.g. running an AWS CLI command or bash script locally). `remote-exec` connects to the newly created remote compute resource over SSH/WinRM to execute commands inside the server.

### Q24: What is Terraform state drift and how do you resolve it?
> **Answer:** Drift occurs when real-world cloud resources differ from what is declared in `.tf` files (due to manual console edits). Running `terraform plan` refreshes state against the cloud and displays the discrepancy. Running `terraform apply` overwrites manual changes and restores the declared code configuration.

### Q25: What is the purpose of Terraform `lifecycle { prevent_destroy = true }`?
> **Answer:** It prevents accidental deletion of critical stateful resources (such as production RDS databases or KMS keys). If a `terraform destroy` or configuration change attempts to delete the resource, Terraform immediately halts with an error.

*(Plus 25 additional Terraform deep-dive questions)*

---

## 4. Docker & Containerization (30 Questions)

### Q26: Why are multi-stage Docker builds mandatory in production?
> **Answer:** Single-stage builds retain compilers, build tools, Linters, and npm devDependencies, resulting in bloated images (>1.2GB) with high CVE counts. Multi-stage builds compile artifacts in temporary intermediate stages and copy **only** production binaries into a clean, minimal Alpine base image (<30MB), reducing pull latency and attack surface.

### Q27: Why should containers never run as the `root` user (UID 0)?
> **Answer:** By default, container processes run as `root` (UID 0) inside the container namespace, which maps to UID 0 on the host if user namespaces are not configured. If an attacker exploits an application vulnerability (e.g. Remote Code Execution), running as root simplifies container breakout attacks. Running as unprivileged `UID 10001` neutralizes this vector.

### Q28: How does Docker layer caching work and how do you optimize Dockerfiles for it?
> **Answer:** Docker executes Dockerfile instructions top-to-bottom, caching intermediate image layers. If a layer changes, all subsequent layers are invalidated and rebuilt. By copying `package*.json` and running `npm ci` **before** copying application source code (`COPY src ./src`), Docker reuses the cached dependency layer on subsequent builds, reducing rebuild time from minutes to seconds.

### Q29: What is the difference between `CMD` and `ENTRYPOINT` in a Dockerfile?
> **Answer:** `ENTRYPOINT` specifies the core binary or executable that always runs when the container starts. `CMD` provides the default arguments passed to that executable. CLI arguments passed to `docker run` override `CMD`, but append to `ENTRYPOINT`.

### Q30: What is the difference between Docker `bridge` and `host` network modes?
> **Answer:** In `bridge` mode (default), Docker creates an isolated network namespace with its own IP and port space, routing through virtual ethernet (`veth`) pairs. In `host` mode, the container shares the host machine's network stack directly without port translation, providing maximum throughput but removing network isolation.

*(Plus 25 additional Docker deep-dive questions)*

---

## 5. CI/CD & GitOps (30 Questions)

### Q31: Why is pull-based GitOps (Argo CD) superior to push-based CI (`kubectl` in CI)?
> **Answer:** 
> 1. **Security:** Push CI pipelines require storing cluster admin credentials in CI runners. Pull GitOps runs in-cluster and pulls from Git, requiring zero cluster credentials in CI runners.
> 2. **Self-Healing:** Argo CD continuously compares Git against the live cluster; if manual drift occurs, it automatically overwrites the cluster to match Git.
> 3. **Auditability:** Git commit history serves as an immutable, cryptographically verifiable audit log of every infrastructure change.

### Q32: What are GitHub Actions Environments and Deployment Protection Rules?
> **Answer:** Environments represent deployment targets (`dev`, `staging`, `production`). Protection rules allow configuring required reviewers (manual approval gates), branch restrictions (`main` only), and environment-specific secrets.

### Q33: How do you implement automated rollbacks in Helm?
> **Answer:** By passing the `--atomic` flag during `helm upgrade --install`. If any pod fails readiness checks or times out within the `--timeout` window, Helm automatically cancels the release and rolls back the cluster state to the previous working revision.

*(Plus 27 additional CI/CD deep-dive questions)*

---

## 6. Linux & Shell Scripting (30 Questions)

### Q34: What does `set -euo pipefail` do in Bash?
> **Answer:**
> * `-e`: Halts script execution immediately on any command error (non-zero exit code).
> * `-u`: Treats unset variables as errors, preventing unbound variable bugs.
> * `-o pipefail`: Causes pipelines (`a | b | c`) to fail if any command fails, rather than only returning the exit code of the last command `c`.

### Q35: What is the Linux `/proc` filesystem?
> **Answer:** `/proc` is a pseudo-filesystem generated dynamically by the Linux kernel in memory. It provides an interface to kernel data structures, hardware info (`/proc/cpuinfo`, `/proc/meminfo`), and running process statistics (`/proc/<PID>/status`, `/proc/<PID>/fd/`).

### Q36: How do you troubleshoot high CPU load when CPU utilization percentage is low?
> **Answer:** High Load Average with low CPU % indicates processes are blocked waiting on **uninterruptible disk I/O (D state)** or kernel lock contention rather than CPU computation cycles. Inspect `iostat -xz 1` to check disk queue depth and await latency.

*(Plus 27 additional Linux deep-dive questions)*

---

## 7. Cloud Networking (30 Questions)

### Q37: Walk me through what happens when a user types `https://app.cloudopscore.io` in a browser.
> **Answer:**
> 1. **DNS Lookup:** Browser checks local cache, queries DNS resolver, and resolves Route 53 canonical alias pointing to the AWS Application Load Balancer.
> 2. **TCP Handshake & TLS Negotiation:** Client establishes TCP 3-way handshake (SYN, SYN-ACK, ACK) on port 443 with the ALB, followed by TLS 1.3 cryptographic handshake (exchanging ACM certificate, validating cipher suites, and establishing symmetric session keys).
> 3. **ALB Routing:** ALB inspects HTTP Host header and URI path (`/`), evaluates target group health, and forwards the HTTP request directly to a healthy Frontend pod IP inside the private subnet via AWS VPC CNI.
> 4. **Nginx Reverse Proxy:** Frontend Nginx web server serves static React bundle or proxies `/api/users` requests to backend service on port 5000.
> 5. **Backend Processing:** Node.js backend handles request, queries RDS PostgreSQL on port 5432, logs structured JSON with `requestId`, and returns HTTP 200 JSON payload to the client.

### Q38: What is CIDR notation and how many usable IPs are in a `/24` subnet in AWS?
> **Answer:** Classless Inter-Domain Routing (CIDR) denotes the network prefix bits. A `/24` has $32 - 24 = 8$ host bits ($2^8 = 256$ total addresses). In AWS, AWS reserves 5 IP addresses (`.0`, `.1`, `.2`, `.3`, `.255`), leaving **251 usable IP addresses**.

*(Plus 28 additional Networking deep-dive questions)*

---

## 8. SRE & Observability (30 Questions)

### Q39: What is the difference between Prometheus and traditional metric tools like Nagios?
> **Answer:** Nagios executes active check scripts and records binary host status (UP/DOWN) without time-series dimensionality. **Prometheus** is a time-series database (TSDB) using a pull model to scrape multi-dimensional metrics with key-value labels, enabling complex mathematical queries with PromQL, dynamic service discovery, and percentile histograms.

### Q40: What is MTTR, MTTD, and MTBF?
> **Answer:**
> * **MTTD (Mean Time to Detect):** Average time from when an incident begins until it is detected by alerting systems.
> * **MTTR (Mean Time to Resolution / Mitigation):** Average time taken to restore service to normal operation after detection.
> * **MTBF (Mean Time Between Failures):** Average time elapsed between one resolved outage and the start of the next incident.

*(Plus 28 additional SRE deep-dive questions)*

---

## 9. DevSecOps & Security (30 Questions)

### Q41: How do you prevent the "Confused Deputy" problem in AWS IAM?
> **Answer:** When granting third-party services or cross-account roles permission to assume IAM roles, enforce an `sts:ExternalId` condition and strictly scoped `aws:SourceArn` conditions in the IAM Trust Policy.

### Q42: What is the difference between RBAC and ABAC in Kubernetes?
> **Answer:** **RBAC (Role-Based Access Control)** grants permissions based on static roles bound to users/groups (e.g. `Role` + `RoleBinding`). **ABAC (Attribute-Based Access Control)** evaluates dynamic attributes (user department, IP address, time of day, resource tags) to make runtime authorization decisions.

*(Plus 28 additional DevSecOps deep-dive questions)*
