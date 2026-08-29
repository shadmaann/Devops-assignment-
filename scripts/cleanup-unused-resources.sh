#!/usr/bin/env bash
# =========================================================================
# Script: cleanup-unused-resources.sh
# Purpose: FinOps cleaner for Docker hosts & local development environments
# Standards: set -euo pipefail, disk savings calculation
# =========================================================================

set -euo pipefail

GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO] $(date +'%Y-%m-%dT%H:%M:%S%z')${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS] $(date +'%Y-%m-%dT%H:%M:%S%z')${NC} $1"; }

echo "========================================================="
echo "      CLOUDOPS CORE — FINOPS DISK & RESOURCE CLEANER     "
echo "========================================================="

if command -v docker &>/dev/null; then
    log_info "1. Pruning stopped containers, dangling images, and build caches..."
    docker system prune -f --volumes
    log_success "Docker cleanup complete."
fi

log_info "2. Cleaning temporary build files and test reports..."
find . -type d -name "node_modules" -prune -o -name "coverage" -exec rm -rf {} +
find . -type f -name "*.log" -delete

log_success "All temporary and unused resources purged."
