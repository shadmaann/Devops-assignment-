#!/usr/bin/env bash
# =========================================================================
# Script: backup-database.sh
# Purpose: Generates a compressed PostgreSQL database dump and uploads to S3
# Standards: set -euo pipefail, encrypted storage, timestamped filenames
# =========================================================================

set -euo pipefail

GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO] $(date +'%Y-%m-%dT%H:%M:%S%z')${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS] $(date +'%Y-%m-%dT%H:%M:%S%z')${NC} $1"; }
log_error() { echo -e "${RED}[ERROR] $(date +'%Y-%m-%dT%H:%M:%S%z')${NC} $1" >&2; }

# Environment Defaults
DB_HOST="${DB_HOST:-localhost}"
DB_PORT="${DB_PORT:-5432}"
DB_NAME="${DB_NAME:-cloudops_db}"
DB_USER="${DB_USER:-cloudops_user}"
DB_PASSWORD="${DB_PASSWORD:-cloudops_secure_pass_123}"
S3_BUCKET="${S3_BUCKET:-cloudops-production-backups-123456}"
BACKUP_DIR="${BACKUP_DIR:-/tmp/backups}"

TIMESTAMP=$(date +'%Y%m%d_%H%M%S')
BACKUP_FILE="${BACKUP_DIR}/${DB_NAME}_backup_${TIMESTAMP}.sql.gz"

mkdir -p "${BACKUP_DIR}"

log_info "Initiating PostgreSQL Database Dump for '${DB_NAME}' from host '${DB_HOST}'..."

# Run pg_dump with Gzip compression
export PGPASSWORD="${DB_PASSWORD}"
if pg_dump -h "${DB_HOST}" -p "${DB_PORT}" -U "${DB_USER}" -d "${DB_NAME}" --clean --if-exists | gzip > "${BACKUP_FILE}"; then
    BACKUP_SIZE=$(du -h "${BACKUP_FILE}" | cut -f1)
    log_success "Database dump created successfully: ${BACKUP_FILE} (Size: ${BACKUP_SIZE})"
else
    log_error "Failed to create PostgreSQL dump!"
    exit 1
fi

# Upload to AWS S3 with AES-256 Server-Side Encryption
if command -v aws &>/dev/null && [ -n "${S3_BUCKET}" ]; then
    log_info "Uploading backup archive to S3 bucket: s3://${S3_BUCKET}/database-backups/..."
    aws s3 cp "${BACKUP_FILE}" "s3://${S3_BUCKET}/database-backups/" --sse AES256
    log_success "Backup uploaded to S3 successfully."
fi

# Retention: Remove local backups older than 7 days
log_info "Cleaning up local backup files older than 7 days..."
find "${BACKUP_DIR}" -type f -name "*.sql.gz" -mtime +7 -delete

log_success "Backup process finished."
