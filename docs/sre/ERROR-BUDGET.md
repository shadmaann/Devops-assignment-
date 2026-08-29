# CloudOps Core — Error Budget Policy & Burn Rate Guide

This document defines how **Error Budgets** balance deployment velocity with platform reliability.

---

## 1. Error Budget Formula & Math

$$\text{Error Budget} = 100\% - \text{Target SLO}$$

For an **Availability SLO of 99.95%** over a **30-day month** ($30 \times 24 \times 60 = 43,200 \text{ minutes}$):

$$\text{Allowed Failure Rate} = 100\% - 99.95\% = 0.05\%$$
$$\text{Monthly Error Budget in Minutes} = 43,200 \times 0.0005 = \mathbf{21.60 \text{ minutes}}$$

---

## 2. Multiwindow Multi-Burn-Rate Alerting Strategy

Instead of alerting on simple static error counts, we implement the **Google SRE Multi-Burn-Rate Alerting Standard**:

* **Burn Rate (1x):** Consumes 100% of the monthly error budget over exactly 30 days. No alert needed.
* **Burn Rate (14.4x):** Consumes **2% of the monthly error budget in 1 hour**. (Severe outage!)
  * **Action:** **P1 Critical Page** -> PagerDuty wakes on-call engineer immediately.
* **Burn Rate (6x):** Consumes **5% of the monthly error budget in 6 hours**.
  * **Action:** **P2 Warning** -> Slack `#cloudops-alerts` notification during business hours.

---

## 3. Error Budget Policy & Consequences

```mermaid
flowchart TD
    BUDGET{"Error Budget Consumed?"}
    BUDGET -->|0% - 50% Consumed| GREEN["GREEN STATUS: Standard Operations<br>Normal CI/CD feature releases permitted."]
    BUDGET -->|50% - 80% Consumed| YELLOW["YELLOW STATUS: Heightened Caution<br>Non-critical releases slowed; SRE reviews test coverage."]
    BUDGET -->|80% - 100% Consumed| ORANGE["ORANGE STATUS: Strict Approval Required<br>Releases require VP of Engineering / Lead SRE sign-off."]
    BUDGET -->|> 100% (Exhausted)| RED["RED STATUS: AUTOMATED RELEASE FREEZE<br>All feature deployments halted. 100% engineering effort<br>redirected to reliability, bug fixes, and infrastructure stabilization."]
```

### Exceptions to Release Freeze:
1. **Security Vulnerability Hotfixes:** Deployments addressing Critical/High CVEs.
2. **Reliability & Performance Fixes:** Deployments specifically designed to remediate the incident or reduce error rates.
