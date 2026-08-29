#!/usr/bin/env bash
# =========================================================================
# Script: bootstrap-argocd.sh
# Purpose: Installs Argo CD, configures AppProject and syncs applications
# Standards: set -euo pipefail, color logging, error handling
# =========================================================================

set -euo pipefail

GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO] $(date +'%Y-%m-%dT%H:%M:%S%z')${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS] $(date +'%Y-%m-%dT%H:%M:%S%z')${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN] $(date +'%Y-%m-%dT%H:%M:%S%z')${NC} $1"; }
log_error() { echo -e "${RED}[ERROR] $(date +'%Y-%m-%dT%H:%M:%S%z')${NC} $1" >&2; }

# 1. Create dedicated Argo CD Namespace
log_info "Creating 'argocd' namespace in Kubernetes..."
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -

# 2. Install Official Argo CD Stable Manifests
log_info "Deploying Argo CD core components..."
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# 3. Wait for Argo CD Server & Application Controller to become Ready
log_info "Waiting for Argo CD components to reach Ready status..."
kubectl rollout status deployment/argocd-server -n argocd --timeout=180s
kubectl rollout status statefulset/argocd-application-controller -n argocd --timeout=180s

log_success "Argo CD control plane installed and healthy."

# 4. Retrieve Initial Admin Password
log_info "Retrieving Argo CD admin credentials..."
ADMIN_PASSWORD=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d)

echo "========================================================="
echo "               ARGO CD ACCESS CREDENTIALS                "
echo "========================================================="
echo " URL:      https://localhost:8080 (via port-forward)"
echo " Username: admin"
echo " Password: ${ADMIN_PASSWORD}"
echo "========================================================="

# 5. Apply AppProject & Application CRDs
log_info "Applying CloudOps AppProject..."
kubectl apply -f argocd/appproject.yaml

log_info "Applying CloudOps Dev Application..."
kubectl apply -f argocd/application-dev.yaml

log_success "GitOps synchronization configured successfully."
log_info "To access Argo CD UI, run: kubectl port-forward svc/argocd-server -n argocd 8080:443"
