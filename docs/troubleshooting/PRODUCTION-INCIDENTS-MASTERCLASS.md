# CloudOps Core — Production Troubleshooting Masterclass (20 Real-World Outages)

This document contains 20 real-world production incident investigations. Each incident follows the standard SRE investigation structure: **Symptoms -> Diagnostic Commands -> Root Cause -> Immediate Fix -> Permanent Prevention**.

---

## The 4-Phase SRE Troubleshooting Framework

```
[1. Triage & Verify] ---> [2. Isolate & Contain] ---> [3. Mitigate Traffic Impact] ---> [4. Permanent Fix]
```

---

## Incident 01: Pod Stuck in `CrashLoopBackOff`
* **Symptoms:** Prometheus fires `PodCrashLooping`; `kubectl get pods` shows `STATUS: CrashLoopBackOff`, restart count rapidly climbing.
* **Diagnostic Commands:**
  ```bash
  kubectl get pods -n cloudops
  kubectl logs -n cloudops <pod-name> --previous
  kubectl describe pod -n cloudops <pod-name>
  ```
* **Root Cause:** Backend attempted to read `process.env.DB_PASSWORD` on startup, but the key was missing from the ConfigMap/Secret, causing an unhandled runtime exception and process exit.
* **Immediate Fix:** Inject missing environment variable via secret patch or hotfix.
* **Permanent Prevention:** Implement schema validation on startup (e.g. `zod` or `joi`) that logs clean startup errors and ensure CI pipelines validate all required environment variables against `.env.example`.

---

## Incident 02: Pod Stuck in `ImagePullBackOff` / `ErrImagePull`
* **Symptoms:** Pod cannot start; status shows `ImagePullBackOff`.
* **Diagnostic Commands:**
  ```bash
  kubectl describe pod -n cloudops <pod-name> | grep -A 10 Events
  ```
* **Root Cause:** EKS Worker Node IAM Role lacked `AmazonEC2ContainerRegistryReadOnly` permissions, or CI tagged the image with a commit SHA that differed from the Helm chart manifest.
* **Immediate Fix:** Re-tag image in ECR or fix the tag in `values.yaml`:
  ```bash
  helm upgrade cloudops helm/application/ --set backend.image.tag="v1.0.0" -n cloudops
  ```
* **Permanent Prevention:** Enforce automated ECR push validation in GitHub Actions and attach IRSA/ECR pull policies to all node groups via Terraform.

---

## Incident 03: Kubernetes Service Unavailable (Empty Endpoints)
* **Symptoms:** Client requests to `http://cloudops-backend:5000` fail with `503 Service Unavailable` or `connection refused`.
* **Diagnostic Commands:**
  ```bash
  kubectl get endpoints cloudops-backend -n cloudops
  kubectl get pods -n cloudops --show-labels
  ```
* **Root Cause:** Label selector mismatch between Service (`app.kubernetes.io/name: cloudops-backend`) and Deployment pod template, or all pods failing Readiness probes.
* **Immediate Fix:** Align selector labels in `service.yaml` and re-apply.
* **Permanent Prevention:** Use `helm lint` and shared labels from `_helpers.tpl` across all templates.

---

## Incident 04: AWS ALB Ingress Returning `502 Bad Gateway`
* **Symptoms:** External users receive HTTP 502 from AWS Application Load Balancer.
* **Diagnostic Commands:**
  ```bash
  # Check AWS ALB target group health
  aws elbv2 describe-target-health --target-group-arn <target-group-arn>
  kubectl logs -n kube-system -l app.kubernetes.io/name=aws-load-balancer-controller
  ```
* **Root Cause:** Backend pod listening on port 5000, but Ingress target group was routing to port 80, or pod was failing the `/nginx-health` probe path.
* **Immediate Fix:** Update target port and healthcheck path in `ingress.yaml`.
* **Permanent Prevention:** Automated Ingress validation in staging smoke test pipeline.

---

## Incident 05: PostgreSQL Database Connection Pool Exhaustion
* **Symptoms:** API latency spikes; Prometheus fires `DatabasePoolWaitingConnections` (>5 waiting queries); API logs show `timeout: client pool full`.
* **Diagnostic Commands:**
  ```sql
  -- Run inside PostgreSQL
  SELECT count(*), state FROM pg_stat_activity GROUP BY state;
  SELECT pid, now() - query_start AS duration, query FROM pg_stat_activity WHERE state != 'idle' ORDER BY duration DESC;
  ```
* **Root Cause:** A long-running unindexed query held connections open, exhausting the pool (`max: 20`).
* **Immediate Fix:** Terminate blocking queries and scale connection pool ceiling:
  ```sql
  SELECT pg_cancel_backend(<PID>);
  ```
* **Permanent Prevention:** Enforce query statement timeouts (`statement_timeout = 5000ms`) and integrate AWS RDS Proxy for connection pooling.

---

## Incident 06: High CPU Throttling in Kubernetes
* **Symptoms:** API response times degrade from 50ms to >2000ms under load, but `kubectl top pod` shows CPU usage at only 80%.
* **Diagnostic Commands:**
  ```bash
  kubectl top pods -n cloudops
  # Inspect container CFS throttle statistics
  kubectl exec -it <pod-name> -n cloudops -- cat /sys/fs/cgroup/cpu/cpu.stat
  ```
* **Root Cause:** Kubernetes Completely Fair Scheduler (CFS) quota throttling. CPU `limits` were set too low (`cpu: 250m`), causing the Linux kernel to throttle execution cycles mid-period.
* **Immediate Fix:** Remove or raise CPU limits to `cpu: 1000m` while keeping requests realistic.
* **Permanent Prevention:** Follow modern Kubernetes SRE best practice: Set realistic CPU `requests` and omit or set very high CPU `limits` to prevent artificial CFS throttling.

---

## Incident 07: Container Terminated with `OOMKilled` (Exit Code 137)
* **Symptoms:** Pods restarting intermittently under heavy traffic; `lastState` reports `OOMKilled`.
* **Diagnostic Commands:**
  ```bash
  kubectl get pod -n cloudops <pod-name> -o yaml | grep -A 8 lastState
  ```
* **Root Cause:** Node.js V8 engine default memory limit (~1.5GB) exceeded the Kubernetes container memory limit (`memory: 512Mi`).
* **Immediate Fix:** Increase container memory limit to `1Gi` and configure Node start flag: `--max-old-space-size=768`.
* **Permanent Prevention:** Set Node.js `--max-old-space-size` to 75% of container memory limit.

---

## Incident 08: Worker Node Disk Full (`DiskPressure`)
* **Symptoms:** Worker node status changes to `NotReady`; pods evicted with `Evicted: DiskPressure`.
* **Diagnostic Commands:**
  ```bash
  kubectl describe node <node-name> | grep -A 5 Conditions
  df -h /var/lib/docker /var/lib/containerd
  ```
* **Root Cause:** Unrotated container log files and legacy dangling images accumulated in `/var/lib/containerd`.
* **Immediate Fix:** Run `docker system prune -af --volumes` or `crictl rmi --prune`.
* **Permanent Prevention:** Enforce log rotation in [daemon.json](file:///c:/Users/Shadmaan%20khan/OneDrive/Desktop/DevOps/ansible/roles/docker/tasks/main.yaml) (`max-size: 50m`, `max-file: 3`) and enable Kubelet image garbage collection (`imageGCHighThresholdPercent: 80`).

---

## Incident 09: Terraform State Lock Contention (`ConditionalCheckFailedException`)
* **Symptoms:** `terraform plan` or `terraform apply` fails with `Error acquiring the state lock`.
* **Diagnostic Commands:**
  ```bash
  aws dynamodb get-item --table-name cloudops-terraform-locks --key '{"LockID":{"S":"platform/terraform.tfstate"}}'
  ```
* **Root Cause:** A developer's local machine crashed or CI runner was terminated mid-apply, leaving the LockID record in DynamoDB.
* **Immediate Fix:** Confirm no active execution is running, then force unlock:
  ```bash
  terraform force-unlock <LOCK_ID>
  ```
* **Permanent Prevention:** Enforce pipeline timeouts and dedicated CI runners.

---

## Incident 10: Terraform State Drift (Manual AWS Console Modifications)
* **Symptoms:** `terraform plan` unexpectedly shows 12 resources to change or destroy without any code edits.
* **Diagnostic Commands:**
  ```bash
  terraform plan -refresh-only
  ```
* **Root Cause:** An engineer manually modified a Security Group or RDS instance type via the AWS Management Console during an emergency.
* **Immediate Fix:** Run `terraform apply` to overwrite manual drift, or update the Terraform code to reflect the approved change and run `terraform refresh`.
* **Permanent Prevention:** Revoke write permissions to the AWS Console in production (enforce IaC-only deployments).

---

## Incident 11: GitHub Actions OIDC Authentication Rejection
* **Symptoms:** CI/CD pipeline fails at `Configure AWS Credentials` with `Could not assume role with OIDC`.
* **Diagnostic Commands:**
  Inspect the `id-token` claims in GitHub Actions debug logs.
* **Root Cause:** The `sub` condition in the IAM Role trust policy (`token.actions.githubusercontent.com:sub`) did not match the GitHub repository name or branch pattern.
* **Immediate Fix:** Update the IAM Role trust policy in [modules/iam/main.tf](file:///c:/Users/Shadmaan%20khan/OneDrive/Desktop/DevOps/terraform/modules/iam/main.tf).
* **Permanent Prevention:** Use `repo:<owner>/<repo>:*` wildcard in IAM trust policies.

---

## Incident 12: Docker Permission Denied on Mounted Volume
* **Symptoms:** Container crashes on startup with `EACCES: permission denied, open '/var/lib/data/file'`.
* **Diagnostic Commands:**
  ```bash
  docker logs <container-id>
  ls -la /host/path
  ```
* **Root Cause:** The container process runs as non-root user `appuser` (UID 10001), but the host-mounted volume was created by root (UID 0).
* **Immediate Fix:** Set ownership on host directory:
  ```bash
  chown -R 10001:10001 /host/path
  ```
* **Permanent Prevention:** Use Kubernetes `securityContext.fsGroup: 10001` which automatically changes volume permissions on mount.

---

## Incident 13: EKS Worker Node Stuck in `NotReady`
* **Symptoms:** Node marked `NotReady`; pods cannot be scheduled.
* **Diagnostic Commands:**
  ```bash
  kubectl describe node <node-name>
  kubectl logs -n kube-system -l k8s-app=aws-node
  ```
* **Root Cause:** AWS VPC CNI ran out of available secondary IP addresses in the private application subnet.
* **Immediate Fix:** Expand subnet CIDR or enable VPC CNI Prefix Delegation (`ENABLE_PREFIX_DELEGATION=true`).
* **Permanent Prevention:** Plan `/24` or `/20` subnets with adequate IP margins.

---

## Incident 14: RDS Database Connectivity Failure from EKS
* **Symptoms:** Backend logs show `getaddrinfo ENOTFOUND` or `connect ETIMEDOUT 10.0.100.25:5432`.
* **Diagnostic Commands:**
  ```bash
  kubectl exec -it deploy/cloudops-backend -n cloudops -- nc -zv <db-host> 5432
  ```
* **Root Cause:** RDS Security Group was missing an inbound rule allowing port 5432 from `sg-eks-nodes`.
* **Immediate Fix:** Add inbound rule referencing `sg-eks-nodes` in [modules/security-groups/main.tf](file:///c:/Users/Shadmaan%20khan/OneDrive/Desktop/DevOps/terraform/modules/security-groups/main.tf).
* **Permanent Prevention:** Enforce Security Group rule matrix via automated Checkov scans.

---

## Incident 15: CoreDNS Resolution Timeout Inside Kubernetes
* **Symptoms:** Microservices intermittently fail to resolve internal service names (`cloudops-backend.cloudops.svc.cluster.local`).
* **Diagnostic Commands:**
  ```bash
  kubectl logs -n kube-system -l k8s-app=kube-dns
  kubectl top pods -n kube-system -l k8s-app=kube-dns
  ```
* **Root Cause:** CoreDNS pods saturated by high DNS query volume multiplied by the default Linux `ndots:5` search path.
* **Immediate Fix:** Scale CoreDNS replicas:
  ```bash
  kubectl scale deployment/coredns -n kube-system --replicas=4
  ```
* **Permanent Prevention:** Deploy NodeLocal DNSCache DaemonSet to cache DNS queries locally on every worker node.

---

## Incident 16: ACM TLS Certificate Expiration / Ingress Validation Error
* **Symptoms:** Browsers show `NET::ERR_CERT_DATE_INVALID` on `https://app.cloudopscore.io`.
* **Diagnostic Commands:**
  ```bash
  aws acm describe-certificate --certificate-arn <cert-arn>
  ```
* **Root Cause:** Domain DNS validation CNAME record was removed from Route 53, causing ACM automated renewal to fail.
* **Immediate Fix:** Re-add DNS validation CNAME in Route 53 to trigger ACM certificate re-issuance.
* **Permanent Prevention:** Configure AWS CloudWatch alarms on ACM certificate expiration (<30 days).

---

## Incident 17: High API Latency Spikes (P99 > 2s)
* **Symptoms:** Prometheus alert `HighAPILatencyP99` fires; users complain of slow search queries.
* **Diagnostic Commands:**
  ```sql
  EXPLAIN ANALYZE SELECT * FROM users WHERE email = 'user@example.com';
  ```
* **Root Cause:** Table grew to 500,000 rows without an index on the `email` column, forcing a full sequential table scan.
* **Immediate Fix:** Add index concurrently:
  ```sql
  CREATE INDEX CONCURRENTLY idx_users_email ON users(email);
  ```
* **Permanent Prevention:** Run query execution plans (`EXPLAIN ANALYZE`) in CI integration tests.

---

## Incident 18: HTTP 5xx Errors During Rolling Deployments
* **Symptoms:** Every time a new deployment is released, 15–20 HTTP 502 errors appear in Grafana.
* **Diagnostic Commands:**
  Inspect ALB access logs during the release window.
* **Root Cause:** Terminating pods shut down immediately upon receiving `SIGTERM` before the ALB updated its target group routing table.
* **Immediate Fix:** Add `preStop` lifecycle sleep hook in [deployment.yaml](file:///c:/Users/Shadmaan%20khan/OneDrive/Desktop/DevOps/kubernetes/backend/deployment.yaml):
  ```yaml
  lifecycle:
    preStop:
      exec:
        command: ["/bin/sh", "-c", "sleep 5"]
  ```
* **Permanent Prevention:** Enforce `preStop` hooks and graceful connection draining across all deployments.

---

## Incident 19: Stuck Helm Deployment (`UPGRADE FAILED`)
* **Symptoms:** `helm upgrade` fails with: `UPGRADE FAILED: another operation is in progress`.
* **Diagnostic Commands:**
  ```bash
  helm list -n cloudops --all
  ```
* **Root Cause:** CI runner timed out mid-upgrade, leaving the Helm release state locked as `pending-upgrade`.
* **Immediate Fix:** Delete the pending release secret:
  ```bash
  kubectl delete secret -n cloudops -l name=cloudops,status=pending-upgrade
  ```
* **Permanent Prevention:** Use `--atomic` and set realistic `--timeout` values in CI pipelines.

---

## Incident 20: Accidental Data Deletion & Point-in-Time Recovery (PITR)
* **Symptoms:** An automated migration script accidentally truncated the `users` table.
* **Diagnostic Commands:**
  Verify table status in PostgreSQL; identify exact timestamp of truncation.
* **Root Cause:** Missing `WHERE` clause in an administrative batch cleanup query.
* **Immediate Fix:** Execute AWS RDS Point-in-Time Recovery (PITR) to 1 minute prior to truncation:
  ```bash
  aws rds restore-db-instance-to-point-in-time \
    --source-db-instance-identifier cloudops-prod-postgres \
    --target-db-instance-identifier cloudops-prod-postgres-pitr \
    --restore-time 2026-08-29T11:45:00Z
  ```
* **Permanent Prevention:** Enforce read-only production database permissions and run all DDL/DML migrations through peer-reviewed automated CI pipelines.
