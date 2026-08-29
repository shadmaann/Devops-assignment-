# CloudOps Core — Service Level Objectives (SLOs) & Indicators (SLIs)

This document defines the quantitative reliability targets for the **CloudOps Core** platform, backed by mathematically verifiable Prometheus metrics.

---

## 1. Terminology Definitions

* **Service Level Indicator (SLI):** A carefully defined quantitative measure of some aspect of the level of service that is provided (e.g. Percentage of successful requests over a 30-day rolling window).
* **Service Level Objective (SLO):** A target value or range of values for a service level that is measured by an SLI (e.g. Availability SLI $\ge 99.95\%$).
* **Service Level Agreement (SLA):** An explicit or implicit contract with users/customers that includes business consequences (penalties/refunds) if the SLO is breached (e.g. 99.9% availability, else 10% billing credit).

---

## 2. Core Production SLOs & SLI Measurement Formulas

```
+----------------------------------------------------------------------------------------------------------------+
| SERVICE / COMPONENT   | SLI METRIC DEFINITION                 | TARGET SLO    | PROMETHEUS PROMQL QUERY               |
+-----------------------+---------------------------------------+---------------+---------------------------------------+
| Backend API           | Availability (% of requests not 5xx)  | 99.95%        | (sum(rate(cloudops_http_requests_     |
|                       | Rolling 30-day window                 |               | total{status_code!~"5.."}[30d])) /    |
|                       |                                       |               | sum(rate(cloudops_http_requests_      |
|                       |                                       |               | total[30d]))) * 100                   |
+-----------------------+---------------------------------------+---------------+---------------------------------------+
| Backend API           | Latency (P95 < 200ms, P99 < 500ms)    | 99.0% of reqs | histogram_quantile(0.99,              |
|                       | Rolling 7-day window                  |               | sum(rate(cloudops_http_request_       |
|                       |                                       |               | duration_seconds_bucket[7d])) by (le))|
+-----------------------+---------------------------------------+---------------+---------------------------------------+
| Database (PostgreSQL) | Connectivity & Query Health           | 99.99%        | avg_over_time(probe_success{job=      |
|                       | Rolling 30-day window                 |               | "rds-health-check"}[30d]) * 100       |
+-----------------------+---------------------------------------+---------------+---------------------------------------+
| Frontend UI           | Liveness & Ingress Availability       | 99.95%        | (sum(rate(nginx_ingress_controller_   |
|                       | Rolling 30-day window                 |               | requests{status=~"2..|3.."}[30d])) /  |
|                       |                                       |               | sum(rate(nginx_ingress_controller_    |
|                       |                                       |               | requests[30d]))) * 100                |
+-----------------------+---------------------------------------+---------------+---------------------------------------+
```

---

## 3. The 4 SRE Golden Signals

| Golden Signal | Metric Tracked in CloudOps Core | PromQL / Collector |
| :--- | :--- | :--- |
| **1. Latency** | Time taken to serve HTTP API requests. | `cloudops_http_request_duration_seconds` |
| **2. Traffic** | Total demand on the system (Requests per second). | `sum(rate(cloudops_http_requests_total[5m]))` |
| **3. Errors** | Rate of requests that fail (Explicit 5xx or bad data). | `sum(rate(cloudops_http_requests_total{status_code=~"5.."}[5m]))` |
| **4. Saturation** | Fraction of system resources utilized (DB pool, Memory, CPU). | `cloudops_db_pool_connections{state="waiting"}` |
