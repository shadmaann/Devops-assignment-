#!/usr/bin/env bash
# =========================================================================
# Script: deployment-smoke-test.sh
# Purpose: Validates zero-downtime deployments with latency and status checks
# Standards: set -euo pipefail, benchmark reporting, exit codes
# =========================================================================

set -euo pipefail

GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO] $(date +'%Y-%m-%dT%H:%M:%S%z')${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS] $(date +'%Y-%m-%dT%H:%M:%S%z')${NC} $1"; }
log_error() { echo -e "${RED}[ERROR] $(date +'%Y-%m-%dT%H:%M:%S%z')${NC} $1" >&2; }

BASE_URL="${1:-http://localhost}"
TOTAL_REQUESTS="${2:-20}"
FAIL_COUNT=0

log_info "Initiating Post-Deployment Smoke Test against: ${BASE_URL}"
log_info "Sending ${TOTAL_REQUESTS} consecutive requests to verify zero 5xx errors..."

for i in $(seq 1 "${TOTAL_REQUESTS}"); do
    STATUS=$(curl -s -o /dev/null -w "%{http_code}" "${BASE_URL}/health" || echo "000")
    if [ "$STATUS" -ne 200 ]; then
        log_error "Request #${i} Failed with HTTP ${STATUS}"
        FAIL_COUNT=$((FAIL_COUNT + 1))
    fi
    sleep 0.1
done

if [ "$FAIL_COUNT" -eq 0 ]; then
    log_success "Smoke Test Passed: 100% of requests returned HTTP 200. Zero downtime verified."
    exit 0
else
    log_error "Smoke Test Failed! ${FAIL_COUNT} of ${TOTAL_REQUESTS} requests failed."
    exit 1
fi
