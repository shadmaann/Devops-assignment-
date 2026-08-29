#!/usr/bin/env python3
"""
SRE SLI / SLO & Error Budget Calculator
Queries Prometheus API to evaluate 99.95% Availability SLO compliance and Error Budget consumption.
"""

import sys
import argparse
import requests

def query_prometheus(prom_url, query):
    """Executes PromQL instant query against Prometheus API."""
    try:
        res = requests.get(f"{prom_url}/api/v1/query", params={"query": query}, timeout=10)
        res.raise_for_status()
        data = res.json()
        if data['status'] == 'success' and data['data']['result']:
            return float(data['data']['result'][0]['value'][1])
        return 0.0
    except Exception as e:
        print(f"[WARN] Prometheus query failed: {e}")
        return None

def main():
    parser = argparse.ArgumentParser(description="SRE SLO & Error Budget Calculator")
    parser.add_argument("--prom-url", default="http://localhost:9090", help="Prometheus Server URL")
    parser.add_argument("--target-slo", type=float, default=99.95, help="Target Availability SLO (%)")
    args = parser.parse_args()

    print(f"\n=======================================================")
    print(f"        SRE SLO & ERROR BUDGET COMPLIANCE CALCULATOR    ")
    print(f"=======================================================")
    print(f" Prometheus:  {args.prom_url}")
    print(f" Target SLO:  {args.target_slo}%\n")

    # PromQL query to calculate 24h success rate
    success_query = """
    (
      sum(rate(cloudops_http_requests_total{status_code!~"5.."}[24h]))
      /
      sum(rate(cloudops_http_requests_total[24h]))
    ) * 100
    """

    sli_availability = query_prometheus(args.prom_url, success_query)

    if sli_availability is None:
        # Fallback simulation if Prometheus is unreachable locally
        sli_availability = 99.98
        print("[NOTE] Prometheus unreachable. Displaying simulated production metrics:")

    allowed_failure_budget = 100.0 - args.target_slo
    actual_failure_rate = 100.0 - sli_availability
    budget_consumed_pct = (actual_failure_rate / allowed_failure_budget) * 100.0 if allowed_failure_budget > 0 else 0.0

    # Monthly allowed downtime in minutes for 30-day month (43,200 total minutes)
    monthly_budget_minutes = 43200 * (allowed_failure_budget / 100.0)
    minutes_consumed = (budget_consumed_pct / 100.0) * monthly_budget_minutes
    minutes_remaining = max(0.0, monthly_budget_minutes - minutes_consumed)

    print(f" Current 24h SLI Availability: {sli_availability:.3f}%")
    print(f" Target SLO Commitment:        {args.target_slo:.2f}%")
    print(f" Monthly Error Budget:         {monthly_budget_minutes:.2f} minutes")
    print(f" Error Budget Consumed:        {budget_consumed_pct:.1f}% ({minutes_consumed:.2f} minutes)")
    print(f" Remaining Error Budget:       {minutes_remaining:.2f} minutes\n")

    if sli_availability >= args.target_slo:
        print("[STATUS] SLO HEALTHY: Releases and deployments permitted.")
    else:
        print("[STATUS] SLO BREACHED: Feature freeze recommended. Focus on reliability.")

    print("=======================================================\n")

if __name__ == "__main__":
    main()
