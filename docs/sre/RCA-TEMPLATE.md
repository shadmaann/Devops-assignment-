# [INCIDENT-YYYY-MM-DD] Root Cause Analysis & Postmortem

* **Incident Title:** [Brief 1-line description of the outage]
* **Date & Time:** [YYYY-MM-DD HH:MM UTC]
* **Severity:** [P1 - Critical / P2 - Major]
* **Incident Commander:** [@name]
* **Lead SRE / Responders:** [@name1, @name2]
* **Duration:** [X hours, Y minutes]
* **Customer Impact:** [e.g. 14,200 requests dropped with HTTP 502, 12 minutes total downtime]

---

## 1. Executive Summary

[2–3 paragraphs summarizing what happened, what was the impact to users, what mitigated the issue, and what primary architectural change will prevent recurrence.]

---

## 2. Chronological Timeline (UTC)

* **14:02** — Automated deployment of `v1.2.0` triggered by CI/CD pipeline.
* **14:05** — Prometheus Alertmanager fires P1 alert: `HighHTTP5xxErrorRate` (>5% errors).
* **14:07** — On-Call SRE paged via PagerDuty; acknowledges incident.
* **14:09** — Incident Commander declares P1 incident; opens war room channel `#inc-20260829-5xx`.
* **14:14** — SRE inspects Kibana logs and identifies database connection pool exhaustion errors.
* **14:17** — SRE executes `helm rollback cloudops 1 -n cloudops` to revert release to `v1.1.0`.
* **14:19** — Error rate returns to 0.01%; P99 latency drops back below 150ms.
* **14:25** — Incident declared resolved; monitoring remains in heightened observation mode.

---

## 3. The 5 Whys Root Cause Analysis

1. **Why did users experience HTTP 502 Bad Gateway errors?**
   * *Because the backend microservice was crashing and failing readiness probes.*
2. **Why was the backend failing readiness probes?**
   * *Because it could not establish new connections to PostgreSQL.*
3. **Why was PostgreSQL refusing new connections?**
   * *Because the total active connection pool exceeded the RDS `max_connections` parameter (100).*
4. **Why did the active connections suddenly exceed 100?**
   * *Because the new code in `v1.2.0` failed to release idle database clients back to the pool in an asynchronous error handler.*
5. **Why was this connection leak not detected before production?**
   * *Because automated integration tests lacked high-concurrency load testing against error handling paths.*

---

## 4. Preventative Action Items & Preventative Measures

| Action Item | Type | Owner | Target Date | Jira Ticket |
| :--- | :--- | :--- | :--- | :--- |
| Fix unhandled connection release in error handler | **Fix** | @backend-lead | 2026-08-30 | JIRA-1042 |
| Add synthetic load testing in CI/CD pipeline | **Prevent** | @sre-lead | 2026-09-05 | JIRA-1043 |
| Configure AWS RDS Proxy to manage connection pooling | **Mitigate** | @cloud-architect | 2026-09-12 | JIRA-1044 |
| Add Prometheus alert on `cloudops_db_pool_connections{state="waiting"}` | **Detect** | @sre-team | 2026-08-31 | JIRA-1045 |
