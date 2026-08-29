#!/usr/bin/env bash
# =========================================================================
# Script: security-audit.sh
# Purpose: Comprehensive DevSecOps audit across IaC, Containers, Code & K8s
# Standards: set -euo pipefail, colored outputs, exit code reporting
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

echo "========================================================="
echo "        CLOUDOPS CORE — DEVSECOPS SECURITY AUDIT         "
echo "========================================================="

# 1. Dependency Vulnerability Audit (Backend & Frontend)
log_info "1. Running Dependency Audit for Application Tier..."
if command -v npm &>/dev/null; then
    (cd application/backend && npm audit --audit-level=high || log_warn "Backend has dependency notices.")
    (cd application/frontend && npm audit --audit-level=high || log_warn "Frontend has dependency notices.")
    log_success "Application dependency audit completed."
else
    log_warn "npm not found. Skipping local npm audit."
fi

# 2. Terraform IaC Security Scan (Checkov & TFLint)
log_info "2. Running Infrastructure as Code (IaC) Security Audit..."
if command -v checkov &>/dev/null; then
    checkov -d terraform/ --framework terraform --config-file security/checkov/.checkov.yaml || log_warn "Checkov reported IaC findings."
    log_success "Checkov IaC scan completed."
else
    log_warn "Checkov not found locally. Install checkov: 'pip install checkov'."
fi

# 3. Container Image Security Scan (Trivy)
log_info "3. Running Container Vulnerability Scan (Trivy)..."
if command -v trivy &>/dev/null; then
    log_info "Scanning Dockerfiles..."
    trivy config application/backend/Dockerfile
    trivy config application/frontend/Dockerfile
    log_success "Container configuration scan completed."
else
    log_warn "Trivy not found locally. Install trivy: https://trivy.dev."
fi

# 4. Kubernetes Manifests Validation (Kubeconform / Kubeval)
log_info "4. Validating Kubernetes Manifests against Security Standards..."
if command -v kubeconform &>/dev/null; then
    kubeconform -summary -strict kubernetes/base/*.yaml kubernetes/backend/*.yaml kubernetes/frontend/*.yaml
    log_success "Kubernetes manifest schema validation passed."
else
    log_warn "kubeconform not found locally. Install kubeconform: 'brew install kubeconform' or download binary."
fi

echo "========================================================="
log_success "DevSecOps Security Audit Finished."
echo "========================================================="
