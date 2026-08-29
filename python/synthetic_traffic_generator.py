#!/usr/bin/env python3
"""
Synthetic Traffic & Load Generator
Simulates realistic user traffic, error bursts, and concurrency to trigger HPA and Prometheus alerts.
"""

import time
import random
import argparse
import requests
from concurrent.futures import ThreadPoolExecutor

def send_request(base_url):
    endpoints = [
        ("/", 200, "GET"),
        ("/health", 200, "GET"),
        ("/ready", 200, "GET"),
        ("/version", 200, "GET"),
        ("/api/users", 200, "GET"),
        ("/api/users", 201, "POST"),
        ("/non-existent-api", 404, "GET")
    ]
    
    path, expected_status, method = random.choice(endpoints)
    url = f"{base_url}{path}"
    
    try:
        if method == "GET":
            res = requests.get(url, timeout=5)
        else:
            payload = {
                "username": f"synthetic_user_{random.randint(1000, 99999)}",
                "email": f"loadtest_{random.randint(1000, 99999)}@cloudopscore.io",
                "full_name": "Synthetic Load Tester",
                "role": "developer"
            }
            res = requests.post(url, json=payload, timeout=5)
        return res.status_code
    except requests.RequestException:
        return 500

def main():
    parser = argparse.ArgumentParser(description="Synthetic Traffic Load Generator")
    parser.add_argument("--url", default="http://localhost:5000", help="Base URL of target service")
    parser.add_argument("--concurrency", type=int, default=10, help="Number of concurrent threads")
    parser.add_argument("--requests", type=int, default=100, help="Total requests to send")
    args = parser.parse_args()

    print(f"\n=======================================================")
    print(f"       CLOUDOPS SYNTHETIC LOAD GENERATOR               ")
    print(f"=======================================================")
    print(f" Target:      {args.url}")
    print(f" Concurrency: {args.concurrency} threads")
    print(f" Total Reqs:  {args.requests}\n")

    start_time = time.time()
    with ThreadPoolExecutor(max_workers=args.concurrency) as executor:
        results = list(executor.map(lambda _: send_request(args.url), range(args.requests)))

    elapsed = time.time() - start_time
    rps = args.requests / elapsed

    status_2xx = sum(1 for s in results if 200 <= s < 300)
    status_4xx = sum(1 for s in results if 400 <= s < 500)
    status_5xx = sum(1 for s in results if s >= 500)

    print(f" Elapsed Time: {elapsed:.2f} seconds")
    print(f" Throughput:   {rps:.2f} requests/sec")
    print(f" 2xx Success:  {status_2xx} ({status_2xx/args.requests*100:.1f}%)")
    print(f" 4xx Client:   {status_4xx} ({status_4xx/args.requests*100:.1f}%)")
    print(f" 5xx Errors:   {status_5xx} ({status_5xx/args.requests*100:.1f}%)\n")
    print("=======================================================\n")

if __name__ == "__main__":
    main()
