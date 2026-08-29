# CloudOps Core — Disaster Recovery (DR) & Business Continuity Plan

This document formalizes the Business Continuity and Disaster Recovery (BCDR) strategy, defining **Recovery Point Objectives (RPO)**, **Recovery Time Objectives (RTO)**, failover protocols, and automated recovery procedures.

---

## 1. Core DR Metrics: RPO and RTO Targets

```
             Disaster Occurs
                    |
  |<--- RPO ------->|<----------- RTO ----------->|
  |                 |                             |
Last Successful   Outage                     Service Fully
Backup Snapshot   Begins                      Restored
```

| Service Tier | Recovery Point Objective (RPO) | Recovery Time Objective (RTO) | Strategy Employed |
| :--- | :--- | :--- | :--- |
| **Zone Outage (Single AZ)** | **RPO = 0 seconds** (Zero data loss) | **RTO < 2 minutes** (Automated) | Multi-AZ EKS Node Groups across 3 AZs + Multi-AZ RDS Synchronous Replication. |
| **Database Corruption / Accidental Deletion** | **RPO < 5 minutes** | **RTO < 15 minutes** | RDS Point-in-Time Recovery (PITR) using continuous WAL transaction logs + S3 dumps. |
| **Region Outage (Total loss of us-east-1)** | **RPO < 15 minutes** | **RTO < 45 minutes** | Cross-Region S3 Replication (CRR) + ECR Image Replication + Terraform IaC spin-up in `us-west-2`. |

---

## 2. Disaster Recovery Architecture Tiers

```mermaid
graph TB
    subgraph Primary_Region ["Primary Region (us-east-1)"]
        subgraph VPC_Primary ["Primary 3-Tier VPC"]
            EKS_PRI["EKS Cluster (us-east-1)<br>Active Microservices"]
            RDS_PRI[("RDS PostgreSQL Primary (AZ-a)")]
            RDS_STANDBY[("RDS Standby Replica (AZ-b)")]
            RDS_PRI ===|Sync Physical Replication (RPO=0)| RDS_STANDBY
        end
        S3_PRI[("S3 Primary Bucket<br>(Versioning Enabled)")]
        ECR_PRI["ECR Registry (us-east-1)"]
    end

    subgraph DR_Secondary_Region ["Disaster Recovery Region (us-west-2)"]
        subgraph VPC_DR ["DR Standby VPC (Provisioned via Terraform)"]
            EKS_DR["EKS Cluster (us-west-2)<br>Cold / Pilot Light Standby"]
            RDS_DR_REPLICA[("RDS Cross-Region Read Replica<br>(Promoted to Primary in DR)")]
        end
        S3_DR[("S3 DR Replica Bucket<br>(Encrypted Backup Storage)")]
        ECR_DR["ECR Registry (us-west-2)"]
    end

    RDS_PRI -.->|Async Cross-Region Replication (RPO < 15m)| RDS_DR_REPLICA
    S3_PRI ===|S3 Cross-Region Replication (CRR)| S3_DR
    ECR_PRI ===|Automated ECR Replication| ECR_DR

    R53["Amazon Route 53 (Global DNS / Health Checks)"]
    R53 -->|Normal Routing (100%)| EKS_PRI
    R53 -.->|Failover Routing (On Primary Outage)| EKS_DR
```

---

## 3. Disaster Scenarios & Step-by-Step Failover Runbooks

### Scenario A: Single Availability Zone Power Failure in `us-east-1a`
* **Impact:** Loss of worker nodes in AZ-a and primary RDS master.
* **Automated Recovery Protocol:**
  1. Route 53 and Application Load Balancer detect unhealthy targets in AZ-a and redirect all traffic to AZ-b and AZ-c within **10 seconds**.
  2. Kubernetes Cluster Autoscaler provisions replacement worker nodes in AZ-b and AZ-c.
  3. RDS PostgreSQL detects master failure, promotes the Standby replica in AZ-b to Primary, and updates DNS endpoints within **60–120 seconds** (RPO = 0).
* **Operator Action:** None required; automated self-healing.

---

### Scenario B: Accidental Table Deletion or Ransomware Attack
* **Impact:** Corrupted records in production PostgreSQL database.
* **Recovery Protocol (Point-in-Time Recovery - PITR):**
  1. Identify exact UTC timestamp immediately prior to corruption (e.g. `2026-08-29T11:45:00Z`).
  2. Restore new RDS instance from continuous transaction logs:
     ```bash
     aws rds restore-db-instance-to-point-in-time \
       --source-db-instance-identifier cloudops-prod-postgres \
       --target-db-instance-identifier cloudops-prod-postgres-restored \
       --restore-time 2026-08-29T11:45:00Z \
       --db-subnet-group-name cloudops-prod-db-subnet-group \
       --vpc-security-group-ids sg-0123456789abcdef0
     ```
  3. Update AWS Secrets Manager secret with new restored database endpoint:
     ```bash
     aws secretsmanager update-secret \
       --secret-id cloudops-prod-rds-credentials \
       --secret-string '{"host":"cloudops-prod-postgres-restored.xxxx.us-east-1.rds.amazonaws.com",...}'
     ```
  4. Restart backend pods to refresh connection pools:
     ```bash
     kubectl rollout restart deployment/cloudops-backend -n cloudops
     ```

---

### Scenario C: Total Region Outage (`us-east-1`)
* **Recovery Protocol (Regional Failover to `us-west-2`):**
  1. **Promote RDS Cross-Region Read Replica:**
     ```bash
     aws rds promote-read-replica \
       --db-instance-identifier cloudops-dr-postgres-replica \
       --region us-west-2
     ```
  2. **Deploy Secondary Infrastructure via Terraform:**
     ```bash
     cd terraform
     terraform apply -var-file="environments/prod-us-west-2.tfvars" -auto-approve
     ```
  3. **Deploy Helm Application Stack:**
     ```bash
     aws eks update-kubeconfig --name cloudops-dr-eks --region us-west-2
     helm upgrade --install cloudops helm/application/ -f helm/application/values-prod.yaml -n cloudops --create-namespace
     ```
  4. **Update Route 53 Global DNS:**
     Update DNS routing policy to point `app.cloudopscore.io` to the `us-west-2` Application Load Balancer.

---

## 4. Disaster Recovery Testing & GameDays

* **Quarterly DR GameDay:** Every 90 days, the SRE team simulates an unannounced zone failure or database corruption in the staging environment.
* **Validation Criteria:**
  1. Service restored within RTO targets (<15 mins for database PITR).
  2. Zero data loss verified by checking row counts and latest transactional timestamps.
  3. Post-GameDay review logged in SRE documentation.
