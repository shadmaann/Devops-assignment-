#!/usr/bin/env bash
# =========================================================================
# Script: restore-database.sh
# Purpose: Disaster recovery restoration from compressed SQL dump
# Standards: set -euo pipefail, confirmation prompt, safety checks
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

BACKUP_FILE="${1:-}"

if [ -z "${BACKUP_FILE}" ]; then
    log_error "Usage: $0 <path-to-backup-file.sql.gz>"
    exit 1
fi

if [ ! -f "${BACKUP_FILE}" ]; then
    log_error "Backup file '${BACKUP_FILE}' does not exist!"
    exit 1
fi

DB_HOST="${DB_HOST:-localhost}"
DB_PORT="${DB_PORT:-5432}"
DB_NAME="${DB_NAME:-cloudops_db}"
DB_USER="${DB_USER:-cloudops_user}"
DB_PASSWORD="${DB_PASSWORD:-cloudops_secure_pass_123}"

log_warn "WARNING: This will overwrite data in database '${DB_NAME}' on host '${DB_HOST}'!"
read -p "Are you sure you want to proceed with restore? (type 'yes' to confirm): " CONFIRM
if [ "${CONFIRM}" != "yes" ]; then
    log_info "Restore operation aborted by user."
    exit 0
fi

log_info "Restoring database from ${BACKUP_FILE}..."
export PGPASSWORD="${DB_PASSWORD}"

gunzip -c "${BACKUP_FILE}" | psql -h "${DB_HOST}" -p "${DB_PORT}" -U "${DB_USER}" -d "${DB_NAME}"

log_success "Database '${DB_NAME}' restored successfully."
