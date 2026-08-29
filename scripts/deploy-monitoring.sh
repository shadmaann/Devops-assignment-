#!/usr/bin/env bash
# =========================================================================
# Script: deploy-monitoring.sh
# Purpose: Deploys Prometheus Operator, Alertmanager, Grafana & ServiceMonitors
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

# 1. Add Prometheus Community Helm Repository
log_info "Adding prometheus-community Helm chart repository..."
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

# 2. Create Monitoring Namespace
log_info "Creating 'monitoring' namespace..."
kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -

# 3. Deploy kube-prometheus-stack
log_info "Deploying kube-prometheus-stack (Prometheus, Grafana, Alertmanager)..."
helm upgrade --install prometheus-stack prometheus-community/kube-prometheus-stack \
  -f monitoring/prometheus/prometheus-values.yaml \
  --namespace monitoring \
  --create-namespace \
  --wait \
  --timeout 10m

log_success "kube-prometheus-stack deployed successfully."

# 4. Apply CloudOps Application ServiceMonitor & Alert Rules
log_info "Applying ServiceMonitor and Alert Rules to 'cloudops' namespace..."
kubectl apply -f monitoring/prometheus/service-monitor.yaml
kubectl apply -f monitoring/prometheus/alert-rules.yaml

log_success "Observability telemetry configuration active."

echo "========================================================="
echo "               GRAFANA ACCESS CREDENTIALS                "
echo "========================================================="
echo " URL:      http://localhost:3000 (via port-forward)"
echo " Username: admin"
echo " Password: cloudops_grafana_secure_pass_123"
echo " Command:  kubectl port-forward svc/prometheus-stack-grafana -n monitoring 3000:80"
echo "========================================================="
