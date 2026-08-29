#!/usr/bin/env bash
# =========================================================================
# Script: health-check.sh
# Purpose: Comprehensive multi-tier health and probe verification
# Standards: set -euo pipefail, color logging, exit code reporting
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

TARGET_URL="${1:-http://localhost:5000}"

echo "========================================================="
echo "        CLOUDOPS CORE — MULTI-TIER HEALTH CHECK          "
echo "========================================================="
log_info "Target Endpoint: ${TARGET_URL}"

# 1. Test Liveness Probe (/health)
log_info "1. Checking Backend Liveness Endpoint (/health)..."
HEALTH_RESPONSE=$(curl -s -w "\nHTTP_STATUS:%{http_code}\nTIME_TOTAL:%{time_total}" "${TARGET_URL}/health" || true)
HTTP_STATUS=$(echo "$HEALTH_RESPONSE" | grep "HTTP_STATUS" | cut -d':' -f2)
LATENCY=$(echo "$HEALTH_RESPONSE" | grep "TIME_TOTAL" | cut -d':' -f2)

if [ "$HTTP_STATUS" -eq 200 ]; then
    log_success "Liveness: Healthy (HTTP 200) - Response Time: ${LATENCY}s"
else
    log_error "Liveness Failed! HTTP Status: ${HTTP_STATUS}"
    exit 1
fi

# 2. Test Readiness Probe (/ready - Database Check)
log_info "2. Checking Backend Readiness Endpoint (/ready)..."
READY_RESPONSE=$(curl -s -w "\nHTTP_STATUS:%{http_code}\nTIME_TOTAL:%{time_total}" "${TARGET_URL}/ready" || true)
READY_STATUS=$(echo "$READY_RESPONSE" | grep "HTTP_STATUS" | cut -d':' -f2)
READY_LATENCY=$(echo "$READY_RESPONSE" | grep "TIME_TOTAL" | cut -d':' -f2)

if [ "$READY_STATUS" -eq 200 ]; then
    log_success "Readiness: Ready (HTTP 200, DB Connected) - Response Time: ${READY_LATENCY}s"
else
    log_error "Readiness Failed! Database unreachable or not ready (HTTP ${READY_STATUS})"
    exit 1
fi

# 3. Test Prometheus Scrape Endpoint (/metrics)
log_info "3. Checking Prometheus Exporter Endpoint (/metrics)..."
METRICS_STATUS=$(curl -s -o /dev/null -w "%{http_code}" "${TARGET_URL}/metrics" || echo "000")

if [ "$METRICS_STATUS" -eq 200 ]; then
    log_success "Telemetry: /metrics actively exporting Prometheus data (HTTP 200)"
else
    log_warn "Telemetry: /metrics returned HTTP ${METRICS_STATUS}"
fi

# 4. Test Version Metadata (/version)
log_info "4. Checking Service Metadata (/version)..."
curl -s "${TARGET_URL}/version" | jq . 2>/dev/null || curl -s "${TARGET_URL}/version"

echo "========================================================="
log_success "All System Health Probes Passed Successfully."
echo "========================================================="
