#!/usr/bin/env python3
"""
Kubernetes Pod & Cluster Health Analyzer
Inspects pod restart counts, OOMKilled events, and pending pods.
"""

import sys
from tabulate import tabulate

try:
    from kubernetes import client, config
except ImportError:
    print("[ERROR] kubernetes Python package missing. Install via 'pip install kubernetes'")
    sys.exit(1)

def main():
    try:
        config.load_kube_config()
    except Exception:
        try:
            config.load_incluster_config()
        except Exception as e:
            print(f"[ERROR] Could not load Kubernetes configuration: {e}")
            sys.exit(1)

    v1 = client.CoreV1Api()
    print("\n=======================================================")
    print("        KUBERNETES SRE POD & HEALTH ANALYZER           ")
    print("=======================================================\n")

    pods = v1.list_pod_for_all_namespaces(watch=False)
    issues = []

    for pod in pods.items:
        ns = pod.metadata.namespace
        pod_name = pod.metadata.name
        phase = pod.status.phase

        # Check container statuses
        if pod.status.container_statuses:
            for cs in pod.status.container_statuses:
                restarts = cs.restart_count
                state = "Running"
                if cs.state.waiting:
                    state = f"Waiting ({cs.state.waiting.reason})"
                elif cs.state.terminated:
                    state = f"Terminated ({cs.state.terminated.reason})"

                # Detect anomalies: High restarts (>3), CrashLoopBackOff, or non-Running
                if restarts > 3 or "CrashLoop" in state or "Error" in state or phase != "Running":
                    issues.append([ns, pod_name, cs.name, restarts, state, phase])

    if issues:
        print(f"[ALERT] Found {len(issues)} degraded or unhealthy container instances:")
        print(tabulate(issues, headers=["Namespace", "Pod Name", "Container", "Restarts", "Status Reason", "Phase"], tablefmt="grid"))
    else:
        print("[SUCCESS] All cluster pods are healthy with zero crash loops detected.")

    print("\n=======================================================\n")

if __name__ == "__main__":
    main()
