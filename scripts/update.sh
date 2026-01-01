#!/bin/bash
#===============================================================================
# Rust Dedicated Server Update Script
# Updates both Rust server and Oxide/uMod
# Target: Hetzner Cloud / Ubuntu 24.04
#===============================================================================

set -euo pipefail

# Configuration
STEAMCMD_DIR="${STEAMCMD_DIR:-/home/rust/steamcmd}"
RUST_DIR="${RUST_DIR:-/home/rust/rust_server}"
OXIDE_URL="https://umod.org/games/rust/download"
STEAM_USER="anonymous"
RUST_USER="rust"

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
if [[ $EUID -ne 0 ]]; then
   log_error "This script must be run as root (use sudo)"
   exit 1
fi

if [[ ! -d "${RUST_DIR}" ]]; then
    log_error "Rust server not found at ${RUST_DIR}"
    exit 1
fi

if [[ ! -d "${STEAMCMD_DIR}" ]]; then
    log_error "SteamCMD not found at ${STEAMCMD_DIR}"
    exit 1
fi

#-------------------------------------------------------------------------------
# Check if server is running
#-------------------------------------------------------------------------------
SERVER_WAS_RUNNING=false
if pgrep -f "RustDedicated" > /dev/null; then
    SERVER_WAS_RUNNING=true
    log_warn "Rust server is running!"
    
    # Check if running interactively
    if [[ -t 0 ]]; then
        read -p "Stop server and continue? [y/N] " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_error "Aborting update"
            exit 1
        fi
    fi
    
    log_info "Stopping server..."
    systemctl stop rust-server || true
    sleep 10
fi

#-------------------------------------------------------------------------------
# Update Rust Dedicated Server
#-------------------------------------------------------------------------------
log_info "Updating Rust Dedicated Server..."

sudo -u "${RUST_USER}" "${STEAMCMD_DIR}/steamcmd.sh" \
    +force_install_dir "${RUST_DIR}" \
    +login "${STEAM_USER}" \
    +app_update 258550 validate \
    +quit

log_info "Rust server updated"

#-------------------------------------------------------------------------------
# Update Oxide/uMod
#-------------------------------------------------------------------------------
log_info "Updating Oxide/uMod..."

cd "${RUST_DIR}"
OXIDE_ZIP="/tmp/oxide.zip"

# Download latest Oxide
wget -O "${OXIDE_ZIP}" "${OXIDE_URL}"

# Extract (overwrites managed DLLs)
unzip -o "${OXIDE_ZIP}" -d "${RUST_DIR}"
rm -f "${OXIDE_ZIP}"

chown -R "${RUST_USER}:${RUST_USER}" "${RUST_DIR}"

log_info "Oxide/uMod updated"

#-------------------------------------------------------------------------------
# Restart server if it was running
#-------------------------------------------------------------------------------
if [[ "${SERVER_WAS_RUNNING}" == "true" ]]; then
    log_info "Restarting server..."
    systemctl start rust-server
fi

#-------------------------------------------------------------------------------
# Complete
#-------------------------------------------------------------------------------
echo ""
log_info "============================================"
log_info "Update complete!"
log_info "============================================"
echo ""
if [[ "${SERVER_WAS_RUNNING}" == "true" ]]; then
    log_info "Server has been restarted"
    log_info "Check status: sudo systemctl status rust-server"
else
    log_info "Start server with: sudo systemctl start rust-server"
fi
