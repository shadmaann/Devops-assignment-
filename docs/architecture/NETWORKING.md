# CloudOps Core — AWS Production Network Architecture & VPC Blueprint

This document defines the production networking standards, CIDR allocations, routing policies, and security group matrix for the **CloudOps Core** platform deployed on Amazon Web Services (AWS).

---

## 1. VPC CIDR Block Planning & Subnet Allocation

The platform utilizes a dedicated `/16` IPv4 CIDR block (`10.0.0.0/16`), providing **65,536 private IP addresses**. The VPC is spread across three Availability Zones (`us-east-1a`, `us-east-1b`, `us-east-1c`) to satisfy AWS Well-Architected multi-AZ high availability standards.

### Subnet Layout Table

| Subnet Identifier | CIDR Block | Usable IPs | Availability Zone | Tier | Routing & Egress |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `public-subnet-1a` | `10.0.1.0/24` | 251 | `us-east-1a` | Public Ingress | Target `0.0.0.0/0` -> Internet Gateway (`igw-xxxx`) |
| `public-subnet-1b` | `10.0.2.0/24` | 251 | `us-east-1b` | Public Ingress | Target `0.0.0.0/0` -> Internet Gateway (`igw-xxxx`) |
| `public-subnet-1c` | `10.0.3.0/24` | 251 | `us-east-1c` | Public Ingress | Target `0.0.0.0/0` -> Internet Gateway (`igw-xxxx`) |
| `private-app-subnet-1a` | `10.0.10.0/24` | 251 | `us-east-1a` | Private App (EKS) | Target `0.0.0.0/0` -> NAT Gateway A (`nat-xxxx`) |
| `private-app-subnet-1b` | `10.0.20.0/24` | 251 | `us-east-1b` | Private App (EKS) | Target `0.0.0.0/0` -> NAT Gateway B (Prod) / A (Dev) |
| `private-app-subnet-1c` | `10.0.30.0/24` | 251 | `us-east-1c` | Private App (EKS) | Target `0.0.0.0/0` -> NAT Gateway C (Prod) / A (Dev) |
| `private-db-subnet-1a` | `10.0.100.0/24`| 251 | `us-east-1a` | Isolated Database | Local VPC Route Only (`10.0.0.0/16` -> `local`) |
| `private-db-subnet-1b` | `10.0.200.0/24`| 251 | `us-east-1b` | Isolated Database | Local VPC Route Only (`10.0.0.0/16` -> `local`) |
| `private-db-subnet-1c` | `10.0.300.0/24`| 251 | `us-east-1c` | Isolated Database | Local VPC Route Only (`10.0.0.0/16` -> `local`) |

> [!NOTE]
> AWS reserves 5 IP addresses per subnet: the network address (`.0`), VPC router (`.1`), DNS resolver (`.2`), future use (`.3`), and broadcast address (`.255`). Thus, a `/24` subnet yields 251 usable IPs.

---

## 2. Kubernetes EKS Tagging Requirements for Subnets

For the AWS Load Balancer Controller and Kubernetes Cluster Autoscaler to discover subnets automatically, standard tags must be applied:

### Public Subnets:
```
kubernetes.io/role/elb = 1
kubernetes.io/cluster/cloudops-prod-eks = shared
```

### Private App Subnets:
```
kubernetes.io/role/internal-elb = 1
kubernetes.io/cluster/cloudops-prod-eks = shared
karpenter.sh/discovery = cloudops-prod-eks
```

---

## 3. Route Tables & Packet Flow

```mermaid
flowchart TD
    Client(("Internet Client")) -->|HTTPS :443| IGW["Internet Gateway (IGW)"]

    subgraph Public_Tier ["Public Subnet Tier"]
        IGW --> ALB["Application Load Balancer (ALB)"]
        NAT_A["NAT Gateway (AZ-a)"]
        NAT_B["NAT Gateway (AZ-b)"]
    end

    subgraph Private_App_Tier ["Private App Tier (EKS Nodes & Pods)"]
        ALB -->|Forward :80 / :5000| EKS_NODES["EKS Worker Node Pool"]
        EKS_NODES -->|Outbound Egress (Image Pulls, APIs)| NAT_A
        EKS_NODES -->|Outbound Egress (AZ-b)| NAT_B
    end

    subgraph Isolated_DB_Tier ["Isolated Database Tier (No Internet Access)"]
        EKS_NODES -->|PostgreSQL :5432 Inbound| RDS_PRIMARY[("RDS Primary (AZ-a)")]
        RDS_PRIMARY ===|Sync Replication| RDS_STANDBY[("RDS Standby (AZ-b)")]
    end

    subgraph AWS_Private_Backbone ["AWS Backbone (VPC Endpoints)"]
        EKS_NODES -->|Zero NAT Cost| VPCE_S3["S3 Gateway Endpoint"]
        EKS_NODES -->|Zero NAT Cost| VPCE_ECR["ECR Interface Endpoint"]
        EKS_NODES -->|Zero NAT Cost| VPCE_SECRETS["Secrets Manager Endpoint"]
    end
```

---

## 4. Security Group Matrix (Zero-Trust Model)

| Security Group | Inbound Rules | Outbound Rules | Purpose |
| :--- | :--- | :--- | :--- |
| **`sg-alb`** (Public ALB) | `0.0.0.0/0` on TCP `80` (HTTP)<br>`0.0.0.0/0` on TCP `443` (HTTPS) | TCP `80`, `5000` to `sg-eks-nodes` | Entry point for all public internet traffic. |
| **`sg-eks-cluster`** (Control Plane) | TCP `443` from `sg-eks-nodes` | TCP `1025-65535` to `sg-eks-nodes` | Protects Kubernetes API server. |
| **`sg-eks-nodes`** (Worker Nodes) | TCP `80`, `5000` from `sg-alb`<br>TCP `443`, `10250` from `sg-eks-cluster`<br>ALL traffic from `sg-eks-nodes` (intra-cluster) | `0.0.0.0/0` (Egress via NAT/VPC Endpoints) | Worker nodes running frontend and backend pods. |
| **`sg-rds-postgres`** (Database) | TCP `5432` from `sg-eks-nodes` **ONLY** | NONE (Egress Disabled) | Fully isolated PostgreSQL database. |
| **`sg-bastion`** (Management) | TCP `22` from Authorized VPN/Admin IP only | Local VPC `10.0.0.0/16` | Administrative SSH access for DB migrations / debugging. |

---

## 5. FinOps & Cost Optimization Strategy

### A. NAT Gateway Cost vs. Single-NAT Strategy
* **Production Configuration:** 1 NAT Gateway per AZ (3 total) ensures zero cross-AZ single points of failure.
  * Cost: `3 × $0.045/hr × 730 hrs ≈ $98.55/month` + data transfer fees.
* **Development / Staging Configuration:** 1 Single Shared NAT Gateway across all AZs.
  * Cost: `1 × $0.045/hr × 730 hrs ≈ $32.85/month` (**saves 66% on NAT infrastructure**).

### B. VPC Endpoints to Eliminate Data Processing Charges
Pulling container images from AWS ECR and downloading files from S3 through NAT Gateways costs **$0.045 per GB** in NAT data transfer fees.
* By provisioning **VPC Gateway Endpoints for S3** (free of charge) and **VPC Interface Endpoints for ECR**, traffic stays on the private AWS network, reducing NAT data transfer costs to **$0.00**.

---

## 6. Network Disaster Recovery & High Availability Metrics

* **Multi-AZ Redundancy:** 3 distinct physical data centers within the region.
* **Failure Scenario:** Total loss of an AWS Availability Zone (e.g. `us-east-1a` power failure):
  1. Route 53 and Application Load Balancer immediately stop routing to AZ-a.
  2. EKS worker nodes in AZ-b and AZ-c scale automatically via Cluster Autoscaler.
  3. RDS PostgreSQL detects master failure and promotes Standby in AZ-b to Primary within **60–120 seconds** with zero data loss (RPO = 0).
