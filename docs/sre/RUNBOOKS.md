# CloudOps Core — Production Incident Response Runbooks

This document contains step-by-step diagnostic workflows, investigation commands, and emergency remediation procedures for on-call SREs.

---

## RUNBOOK-01: High HTTP 5xx Error Rate Spike

### 1. Symptoms & Alert
* **Alert:** `HighHTTP5xxErrorRate` (5xx rate > 1% over 2 minutes).
* **Impact:** Customer requests dropping with HTTP 500 / 502 / 503 errors.

### 2. Immediate Investigation Commands
```bash
# 1. Check current deployment rollout and pod status
kubectl get pods -n cloudops -o wide

# 2. Inspect latest application error logs in Kibana or directly via kubectl
kubectl logs -n cloudops -l app.kubernetes.io/name=cloudops-backend --tail=100 | grep -i "error"

# 3. Check if recent deployment occurred
kubectl rollout history deployment/cloudops-backend -n cloudops
```

### 3. Mitigation Actions
* **If related to recent deployment:** Rollback immediately:
  ```bash
  helm rollback cloudops -n cloudops
  ```
* **If caused by sudden traffic spike:** Manually scale up backend replicas:
  ```bash
  kubectl scale deployment/cloudops-backend --replicas=8 -n cloudops
  ```

---

## RUNBOOK-02: High API Latency (P99 > 500ms)

### 1. Symptoms & Alert
* **Alert:** `HighAPILatencyP99` (P99 latency > 500ms over 3 minutes).
* **Impact:** Slow page loads, client timeouts.

### 2. Immediate Investigation Commands
```bash
# 1. Check CPU and Memory throttling on backend pods
kubectl top pods -n cloudops

# 2. Check Database CPU and active queries on RDS PostgreSQL
aws rds describe-db-instances --db-instance-identifier cloudops-dev-postgres --query "DBInstances[0].DBInstanceStatus"

# 3. Inspect PostgreSQL slow query logs
kubectl exec -it $(kubectl get pod -n cloudops -l app.kubernetes.io/name=cloudops-backend -o jsonpath="{.items[0].metadata.name}") -n cloudops -- psql -h $DB_HOST -U $DB_USER -d $DB_NAME -c "SELECT pid, now() - query_start AS duration, query FROM pg_stat_activity WHERE state != 'idle' ORDER BY duration DESC LIMIT 5;"
```

### 3. Mitigation Actions
* Terminate hanging long-running query:
  ```sql
  SELECT pg_cancel_backend(<PID>);
  ```
* Restart degraded backend pods:
  ```bash
  kubectl rollout restart deployment/cloudops-backend -n cloudops
  ```

---

## RUNBOOK-03: Pod CrashLoopBackOff & OOMKilled

### 1. Symptoms & Alert
* **Alert:** `PodCrashLooping` (>2 restarts/min).
* **Impact:** Pod repeatedly crashing on startup.

### 2. Immediate Investigation Commands
```bash
# 1. Identify crashed pod and exit code
kubectl get pods -n cloudops

# 2. Check previous container termination logs
kubectl logs -n cloudops <crashed-pod-name> --previous

# 3. Check if container was terminated due to OOM (Out Of Memory)
kubectl get pod -n cloudops <crashed-pod-name> -o yaml | grep -A 8 lastState
```

### 3. Mitigation Actions
* **If Exit Code 137 (OOMKilled):** Increase memory limit in `values.yaml`:
  ```bash
  helm upgrade cloudops helm/application/ --set backend.resources.limits.memory="1Gi" -n cloudops
  ```
* **If Configuration Error (missing DB password or env var):** Verify Secrets and ConfigMaps:
  ```bash
  kubectl get secret -n cloudops cloudops-backend-secret -o yaml
  ```

---

## RUNBOOK-04: PostgreSQL Connection Pool Exhaustion

### 1. Symptoms & Alert
* **Alert:** `DatabasePoolWaitingConnections` (>5 queries waiting in pool).
* **Impact:** Backend API hangs, requests time out waiting for a free DB client.

### 2. Immediate Investigation Commands
```bash
# 1. Query current active connection count vs max_connections in PostgreSQL
kubectl exec -it deploy/cloudops-backend -n cloudops -- psql -h $DB_HOST -U $DB_USER -d $DB_NAME -c "SELECT count(*) FROM pg_stat_activity; SHOW max_connections;"
```

### 3. Mitigation Actions
* Terminate idle in transaction connections:
  ```sql
  SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE state = 'idle in transaction' AND now() - state_change > interval '5 minutes';
  ```
* Increase backend pool size in `values.yaml` (`dbPoolMax: 30`).

---

## RUNBOOK-05: Terraform State Lock Contention

### 1. Symptoms
* Running `terraform apply` fails with: `Error: Error acquiring the state lock: ConditionalCheckFailedException`.

### 2. Investigation & Remediation
```bash
# 1. Identify the Lock ID from error output (e.g. 7f2a1b9c-xxxx)
# 2. Confirm with the platform team that no other engineer or CI pipeline is actively applying changes.
# 3. Force-unlock the state lock
terraform force-unlock <LOCK_ID>
```
