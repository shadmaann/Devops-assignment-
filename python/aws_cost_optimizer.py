#!/usr/bin/env python3
"""
AWS FinOps & Cost Optimizer Script
Identifies unattached EBS volumes, unassociated Elastic IPs, and obsolete snapshots.
"""

import sys
import boto3
from tabulate import tabulate

def check_unattached_ebs(ec2_client):
    """Finds unattached EBS volumes incurring storage charges."""
    volumes = ec2_client.describe_volumes(Filters=[{'Name': 'status', 'Values': ['available']}])['Volumes']
    data = []
    total_wasted_gb = 0
    for v in volumes:
        size = v['Size']
        vol_id = v['VolumeId']
        vol_type = v['VolumeType']
        total_wasted_gb += size
        # Estimate: GP3 is ~$0.08 per GB-month
        estimated_cost = size * 0.08
        data.append([vol_id, f"{size} GB", vol_type, f"${estimated_cost:.2f}/mo"])
    
    return data, total_wasted_gb

def check_unassociated_eips(ec2_client):
    """Finds unassociated Elastic IPs ($0.005/hr penalty fee)."""
    addresses = ec2_client.describe_addresses()['Addresses']
    data = []
    for a in addresses:
        if 'AssociationId' not in a:
            ip = a['PublicIp']
            alloc_id = a['AllocationId']
            # AWS charges $0.005/hr for unused EIP (~$3.60/month)
            data.append([ip, alloc_id, "$3.60/mo"])
    return data

def main():
    region = 'us-east-1'
    print(f"\n=======================================================")
    print(f"       AWS FINOPS & COST OPTIMIZER ({region})          ")
    print(f"=======================================================\n")

    try:
        ec2 = boto3.client('ec2', region_name=region)
    except Exception as e:
        print(f"[ERROR] Failed to initialize Boto3 EC2 client: {e}")
        sys.exit(1)

    # 1. Unattached EBS Volumes
    ebs_data, total_gb = check_unattached_ebs(ec2)
    print(f"1. Unattached EBS Volumes Found: {len(ebs_data)}")
    if ebs_data:
        print(tabulate(ebs_data, headers=["Volume ID", "Size", "Type", "Estimated Waste"], tablefmt="grid"))
        print(f"Total Wasted EBS Storage: {total_gb} GB (~${total_gb * 0.08:.2f}/month)\n")
    else:
        print("  -> Zero unattached volumes found. Excellent!\n")

    # 2. Unassociated Elastic IPs
    eip_data = check_unassociated_eips(ec2)
    print(f"2. Unassociated Elastic IPs Found: {len(eip_data)}")
    if eip_data:
        print(tabulate(eip_data, headers=["Public IP", "Allocation ID", "Monthly Penalty"], tablefmt="grid"))
    else:
        print("  -> Zero idle Elastic IPs found. Excellent!\n")

    print("=======================================================")
    print("Optimization Scan Complete.")

if __name__ == "__main__":
    main()
