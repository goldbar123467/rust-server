#!/bin/bash
#===============================================================================
# Rust Server Wipe Script
# Performs map wipe or full BP wipe
# Target: Hetzner Cloud / Ubuntu 24.04
#===============================================================================

set -euo pipefail

# Configuration
RUST_DIR="${RUST_DIR:-/home/rust/rust_server}"
SERVER_IDENTITY="${SERVER_IDENTITY:-main}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() { echo -e "${GREEN}[INFO]${NC} $(date '+%Y-%m-%d %H:%M:%S') - $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $(date '+%Y-%m-%d %H:%M:%S') - $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $(date '+%Y-%m-%d %H:%M:%S') - $1"; }

#-------------------------------------------------------------------------------
# Parse arguments
#-------------------------------------------------------------------------------
WIPE_TYPE="${1:-}"
FORCE="${2:-}"

usage() {
    echo "Usage: $0 <map|full> [--force]"
    echo ""
    echo "Wipe types:"
    echo "  map  - Wipe map only (keeps blueprints)"
    echo "  full - Wipe map and blueprints"
    echo ""
    echo "Options:"
    echo "  --force  Skip confirmation prompt"
    exit 1
}

if [[ -z "${WIPE_TYPE}" ]]; then
    usage
fi

if [[ "${WIPE_TYPE}" != "map" && "${WIPE_TYPE}" != "full" ]]; then
    log_error "Invalid wipe type: ${WIPE_TYPE}"
    usage
fi

#-------------------------------------------------------------------------------
# Confirm wipe
#-------------------------------------------------------------------------------
SAVE_DIR="${RUST_DIR}/server/${SERVER_IDENTITY}"

if [[ ! -d "${SAVE_DIR}" ]]; then
    log_error "Save directory not found: ${SAVE_DIR}"
    exit 1
fi

echo ""
log_warn "========================================="
log_warn "       WIPE CONFIRMATION REQUIRED       "
log_warn "========================================="
echo ""
log_info "Wipe type: ${WIPE_TYPE}"
log_info "Save directory: ${SAVE_DIR}"
echo ""

if [[ "${WIPE_TYPE}" == "map" ]]; then
    log_info "This will DELETE:"
    log_info "  - Map files (*.map)"
    log_info "  - Save files (*.sav)"
    log_info "  - Player death data"
    log_info "  - Player state data"
    echo ""
    log_info "This will KEEP:"
    log_info "  - Player blueprints"
elif [[ "${WIPE_TYPE}" == "full" ]]; then
    log_warn "This will DELETE EVERYTHING:"
    log_warn "  - Map files"
    log_warn "  - Save files"
    log_warn "  - Player blueprints"
    log_warn "  - All player data"
fi

echo ""

if [[ "${FORCE}" != "--force" ]]; then
    read -p "Are you sure you want to proceed? Type 'WIPE' to confirm: " CONFIRM
    
    if [[ "${CONFIRM}" != "WIPE" ]]; then
        log_error "Wipe cancelled"
        exit 1
    fi
fi

#-------------------------------------------------------------------------------
# Check if server is running
#-------------------------------------------------------------------------------
if pgrep -f "RustDedicated" > /dev/null; then
    log_info "Stopping server..."
    systemctl stop rust-server || "${SCRIPT_DIR}/stop.sh" || true
    sleep 10
fi

#-------------------------------------------------------------------------------
# Create pre-wipe backup
#-------------------------------------------------------------------------------
log_info "Creating pre-wipe backup..."
"${SCRIPT_DIR}/backup.sh" || log_warn "Backup failed, continuing anyway"

#-------------------------------------------------------------------------------
# Perform wipe
#-------------------------------------------------------------------------------
log_info "Performing ${WIPE_TYPE} wipe..."

if [[ "${WIPE_TYPE}" == "map" ]]; then
    # Map wipe - remove only map and procedural data
    rm -f "${SAVE_DIR}/"*.map 2>/dev/null || true
    rm -f "${SAVE_DIR}/"*.sav 2>/dev/null || true
    rm -f "${SAVE_DIR}/"*.sav.* 2>/dev/null || true
    rm -f "${SAVE_DIR}/player.deaths."*.db 2>/dev/null || true
    rm -f "${SAVE_DIR}/player.states."*.db 2>/dev/null || true
    log_info "Map data wiped (blueprints preserved)"
    
elif [[ "${WIPE_TYPE}" == "full" ]]; then
    # Full wipe - remove everything including blueprints
    rm -f "${SAVE_DIR}/"*.map 2>/dev/null || true
    rm -f "${SAVE_DIR}/"*.sav 2>/dev/null || true
    rm -f "${SAVE_DIR}/"*.sav.* 2>/dev/null || true
    rm -f "${SAVE_DIR}/"*.db 2>/dev/null || true
    rm -f "${SAVE_DIR}/player.blueprints."* 2>/dev/null || true
    log_info "Full wipe complete (map + blueprints)"
fi

#-------------------------------------------------------------------------------
# Optional: Generate new seed
#-------------------------------------------------------------------------------
if [[ -t 0 && "${FORCE}" != "--force" ]]; then
    read -p "Generate new random seed? [y/N] " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        NEW_SEED=$((RANDOM * RANDOM % 2147483647))
        log_info "New seed: ${NEW_SEED}"
        log_info "Update SERVER_SEED environment variable or start.sh"
        echo ""
        echo "export SERVER_SEED=${NEW_SEED}"
    fi
fi

#-------------------------------------------------------------------------------
# Complete
#-------------------------------------------------------------------------------
echo ""
log_info "============================================"
log_info "Wipe complete!"
log_info "============================================"
echo ""
log_info "Start server with: sudo systemctl start rust-server"
