#!/usr/bin/env bash
# =========================================================================
# Script: configure-kubectl.sh
# Purpose: Configures local kubeconfig to authenticate with AWS EKS cluster
# Standards: set -euo pipefail, robust logging, parameter validation
# =========================================================================

set -euo pipefail

GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO] $(date +'%Y-%m-%dT%H:%M:%S%z')${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS] $(date +'%Y-%m-%dT%H:%M:%S%z')${NC} $1"; }
log_error() { echo -e "${RED}[ERROR] $(date +'%Y-%m-%dT%H:%M:%S%z')${NC} $1" >&2; }

CLUSTER_NAME="${CLUSTER_NAME:-cloudops-dev-eks}"
AWS_REGION="${AWS_REGION:-us-east-1}"

# Verify AWS CLI and kubectl
if ! command -v aws &>/dev/null; then
    log_error "AWS CLI not found. Please install AWS CLI."
    exit 1
fi

if ! command -v kubectl &>/dev/null; then
    log_error "kubectl not found. Please install kubectl."
    exit 1
fi

log_info "Updating kubeconfig context for cluster '${CLUSTER_NAME}' in region '${AWS_REGION}'..."
aws eks update-kubeconfig --name "${CLUSTER_NAME}" --region "${AWS_REGION}"

log_success "Kubeconfig successfully updated."

# Verify cluster connectivity
log_info "Testing cluster API connectivity..."
kubectl cluster-info

log_info "Listing connected worker nodes..."
kubectl get nodes -o wide

log_info "Listing core system pods in kube-system namespace..."
kubectl get pods -n kube-system

log_success "Cluster verification completed successfully."
