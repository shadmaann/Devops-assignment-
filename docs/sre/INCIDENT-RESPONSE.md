# CloudOps Core — Incident Management & Response Framework

This document outlines the standard operating procedures for managing, escalating, and resolving production incidents.

---

## 1. Incident Severity Matrix

| Severity | Definition & Impact | Initial Response SLA | Escalation Target |
| :--- | :--- | :--- | :--- |
| **P1 - Critical** | **Total Outage or Data Loss.** Core API is down, customer traffic failing (>1% 5xx), or security breach in progress. | **< 5 minutes** | On-Call SRE + Incident Commander + Tech Lead (PagerDuty) |
| **P2 - Major** | **Degraded Service.** Severe latency spikes (P99 > 1s), partial feature failure, or non-critical microservice down. | **< 15 minutes** | On-Call SRE + Secondary Responder (Slack `#cloudops-incidents`) |
| **P3 - Minor** | **Low-Impact Issue.** Intermittent errors with available workarounds; single pod crash with successful restart. | **< 2 hours** | DevOps On-Call (Normal business hours) |
| **P4 - Info** | **Cosmetic / Non-Urgent.** Minor UI glitches or non-blocking pipeline warning notices. | **Next sprint** | Jira Backlog |

---

## 2. Incident Response Team Roles (Incident Command System)

During a P1 or P2 incident, clear division of responsibilities prevents chaos:

1. **Incident Commander (IC):**
   * Holds the highest authority during the incident.
   * Directs investigations, delegates tasks, and maintains overall operational focus.
   * Does NOT touch the keyboard or debug directly—manages the responders.
2. **Operations / Technical Lead:**
   * Hands-on SRE engineer diagnosing logs, Prometheus metrics, and executing rollback/scaling commands.
3. **Scribe:**
   * Documents chronological timeline of events, hypotheses tested, commands run, and key findings in real-time.
4. **Communications Lead:**
   * Posts periodic status updates (every 15–30 mins) to external status pages and internal stakeholders (`#incident-updates`).

---

## 3. Step-by-Step Incident Lifecycle

```
[1. Detect & Page] ---> [2. Triage & Declare] ---> [3. Swarm & Diagnose]
                                                            |
                                                            v
[6. Blameless Postmortem] <-- [5. Resolve & Verify] <-- [4. Mitigate & Stabilize]
```

1. **Detect:** PagerDuty receives P1 alert from Prometheus Alertmanager.
2. **Declare:** On-call engineer joins the dedicated incident Slack channel (`#inc-YYYYMMDD-description`) and declares Incident Commander.
3. **Diagnose:** Responders inspect Grafana dashboards and Kibana structured logs using runbooks.
4. **Mitigate:** Priority is **restoring customer service immediately** (e.g. `helm rollback`, scaling replicas, or toggling feature flags), NOT perfecting a root-cause fix under pressure.
5. **Resolve:** Verify error rate returns to 0% and latency stabilizes.
6. **Postmortem:** Schedule blameless Root Cause Analysis (RCA) within 48 hours.
