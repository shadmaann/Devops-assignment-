#!/usr/bin/env bash
# =========================================================================
# Script: deploy-logging.sh
# Purpose: Deploys Elasticsearch, Kibana & Fluent Bit DaemonSet in Kubernetes
# Standards: set -euo pipefail, color logging, error handling
# =========================================================================

set -euo pipefail

GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO] $(date +'%Y-%m-%dT%H:%M:%S%z')${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS] $(date +'%Y-%m-%dT%H:%M:%S%z')${NC} $1"; }
log_error() { echo -e "${RED}[ERROR] $(date +'%Y-%m-%dT%H:%M:%S%z')${NC} $1" >&2; }

# 1. Create Logging Namespace
log_info "Creating 'logging' namespace in Kubernetes..."
kubectl create namespace logging --dry-run=client -o yaml | kubectl apply -f -

# 2. Deploy Elasticsearch Storage & Service
log_info "Deploying Elasticsearch StatefulSet..."
kubectl apply -f logging/elasticsearch/elasticsearch.yaml

# 3. Deploy Kibana Dashboard
log_info "Deploying Kibana..."
kubectl apply -f logging/elasticsearch/kibana.yaml

# 4. Deploy Fluent Bit DaemonSet
log_info "Deploying Fluent Bit log shipping DaemonSet..."
kubectl apply -f logging/fluent-bit/fluent-bit-config.yaml

# 5. Wait for Log Pipeline to reach Ready status
log_info "Waiting for Elasticsearch and Kibana pods to initialize..."
kubectl rollout status statefulset/elasticsearch -n logging --timeout=300s
kubectl rollout status deployment/kibana -n logging --timeout=300s
kubectl rollout status daemonset/fluent-bit -n logging --timeout=180s

log_success "Centralized EFK Logging Stack deployed successfully."

echo "========================================================="
echo "                KIBANA LOG DASHBOARD ACCESS              "
echo "========================================================="
echo " URL:      http://localhost:5601 (via port-forward)"
echo " Command:  kubectl port-forward svc/kibana -n logging 5601:5601"
echo " Index:    cloudops-k8s-*"
echo "========================================================="
