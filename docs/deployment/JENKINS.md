# Jenkins vs. GitHub Actions — Enterprise Architecture Comparison

This document provides a deep architectural comparison between **Jenkins** and **GitHub Actions** for CI/CD workflows within modern cloud-native environments.

---

## 1. Architectural Comparison Matrix

| Architectural Dimension | GitHub Actions (Cloud-Native Standard) | Jenkins (Traditional Enterprise CI) |
| :--- | :--- | :--- |
| **Hosting & Infrastructure** | **Fully Managed / Serverless SaaS** (Optional self-hosted runners). Zero master server to maintain or patch. | **Self-Managed Controller-Agent Model**. Requires dedicated EC2/VM instances or Kubernetes Pods. |
| **Authentication & IAM** | **Native AWS IAM OIDC Federation** (Zero static secrets, short-lived 1hr STS tokens). | **Stored Credentials** via Jenkins Credentials Store (`AWS_ACCESS_KEY_ID` or IAM instance profiles). |
| **Pipeline Definition** | Declarative YAML workflows (`.github/workflows/*.yml`). Native Git event triggers. | Groovy-based DSL (`Jenkinsfile`) — Declarative or Scripted pipelines. |
| **Agent Scaling** | GitHub-hosted ephemeral virtual machines created and destroyed on demand. | Ephemeral Kubernetes Pod Agents (`kubernetes-plugin`) or static EC2 Agent Fleets. |
| **Maintenance Overhead** | **Near Zero:** Managed by GitHub; automated runner OS updates. | **High:** Requires regular Jenkins core updates, JVM heap tuning, and plugin vulnerability patching. |
| **Extensibility & Plugins** | GitHub Marketplace Actions (isolated container steps or Node.js modules). | 1,800+ Jenkins Community Plugins (Executes in JVM memory; potential plugin conflicts). |
| **Cost Model** | Included in GitHub Enterprise / Per-minute runner billing (Free tier available). | Infrastructure cost (EC2/EKS compute for master + agents) + Engineering maintenance hours. |

---

## 2. Dynamic Kubernetes Agents in Jenkins

In enterprise Jenkins architectures running on AWS EKS, we use the **Jenkins Kubernetes Cloud Plugin**:
1. When a build job is triggered, the Jenkins Controller talks to the Kubernetes API.
2. It spins up an ephemeral pod containing multiple container definitions (`node`, `docker`, `helm`, `trivy`).
3. Each pipeline stage executes inside its designated container:
   ```groovy
   container('helm') {
       sh 'helm upgrade --install cloudops helm/application/'
   }
   ```
4. Once the pipeline completes (success or failure), the Kubernetes pod is automatically destroyed, ensuring **zero build artifact residue or state contamination**.

---

## 3. When to Choose Which Tool

### Choose GitHub Actions when:
* Code is hosted on GitHub.
* The team wants minimal infrastructure maintenance overhead.
* The organization prioritizes zero-secret OIDC cloud authentication.
* Fast setup with community actions is preferred.

### Choose Jenkins when:
* The enterprise requires strict air-gapped on-premise deployments with zero internet connectivity.
* Highly complex, imperative procedural build logic with thousands of legacy build scripts exists.
* The organization already maintains dedicated Jenkins platform engineering teams.
