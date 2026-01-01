#!/bin/bash
#===============================================================================
# Rust Server Backup Script
# Backs up saves and config to local directory or S3
# Target: Hetzner Cloud / Ubuntu 24.04
#===============================================================================

set -euo pipefail

# Configuration
RUST_DIR="${RUST_DIR:-/home/rust/rust_server}"
BACKUP_DIR="${BACKUP_DIR:-/home/rust/backups}"
S3_BUCKET="${S3_BUCKET:-}"  # Set to enable S3 backup
RETENTION_DAYS="${RETENTION_DAYS:-7}"
SERVER_IDENTITY="${SERVER_IDENTITY:-main}"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() { echo -e "${GREEN}[INFO]${NC} $(date '+%Y-%m-%d %H:%M:%S') - $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $(date '+%Y-%m-%d %H:%M:%S') - $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $(date '+%Y-%m-%d %H:%M:%S') - $1"; }

#-------------------------------------------------------------------------------
# Pre-flight checks
#-------------------------------------------------------------------------------
if [[ ! -d "${RUST_DIR}" ]]; then
    log_error "Rust server not found at ${RUST_DIR}"
    exit 1
fi

#-------------------------------------------------------------------------------
# Create backup directory
#-------------------------------------------------------------------------------
mkdir -p "${BACKUP_DIR}"

#-------------------------------------------------------------------------------
# Create backup
#-------------------------------------------------------------------------------
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_NAME="rust-backup-${TIMESTAMP}.tar.gz"
BACKUP_PATH="${BACKUP_DIR}/${BACKUP_NAME}"

log_info "Creating backup: ${BACKUP_NAME}"

# Determine what to backup
BACKUP_PATHS=()

# Server saves
if [[ -d "${RUST_DIR}/server/${SERVER_IDENTITY}" ]]; then
    BACKUP_PATHS+=("server/${SERVER_IDENTITY}")
fi

# Oxide config and data
if [[ -d "${RUST_DIR}/oxide/config" ]]; then
    BACKUP_PATHS+=("oxide/config")
fi
if [[ -d "${RUST_DIR}/oxide/data" ]]; then
    BACKUP_PATHS+=("oxide/data")
fi

if [[ ${#BACKUP_PATHS[@]} -eq 0 ]]; then
    log_error "No data to backup"
    exit 1
fi

# Create tarball
tar -czf "${BACKUP_PATH}" \
    -C "${RUST_DIR}" \
    "${BACKUP_PATHS[@]}" \
    2>/dev/null || {
        log_error "Failed to create backup"
        exit 1
    }

BACKUP_SIZE=$(du -h "${BACKUP_PATH}" | cut -f1)
log_info "Local backup created: ${BACKUP_PATH} (${BACKUP_SIZE})"

#-------------------------------------------------------------------------------
# Upload to S3 (if configured)
#-------------------------------------------------------------------------------
if [[ -n "${S3_BUCKET}" ]]; then
    if command -v aws &>/dev/null; then
        log_info "Uploading to S3: s3://${S3_BUCKET}/backups/${BACKUP_NAME}"
        if aws s3 cp "${BACKUP_PATH}" "s3://${S3_BUCKET}/backups/${BACKUP_NAME}"; then
            log_info "S3 upload complete"
        else
            log_warn "S3 upload failed"
        fi
    else
        log_warn "AWS CLI not found, skipping S3 upload"
        log_warn "Install with: apt install awscli"
    fi
fi

#-------------------------------------------------------------------------------
# Clean old backups
#-------------------------------------------------------------------------------
log_info "Cleaning backups older than ${RETENTION_DAYS} days..."
DELETED_COUNT=$(find "${BACKUP_DIR}" -name "rust-backup-*.tar.gz" -mtime +${RETENTION_DAYS} -delete -print | wc -l)
if [[ "${DELETED_COUNT}" -gt 0 ]]; then
    log_info "Deleted ${DELETED_COUNT} old backup(s)"
fi

#-------------------------------------------------------------------------------
# List current backups
#-------------------------------------------------------------------------------
BACKUP_COUNT=$(find "${BACKUP_DIR}" -name "rust-backup-*.tar.gz" | wc -l)
TOTAL_SIZE=$(du -sh "${BACKUP_DIR}" 2>/dev/null | cut -f1)
log_info "Total backups: ${BACKUP_COUNT} (${TOTAL_SIZE})"

log_info "Backup complete"
