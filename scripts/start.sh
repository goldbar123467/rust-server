#!/bin/bash
#===============================================================================
# Rust Dedicated Server Start Script
# Target: Hetzner Cloud CPX41 (8 vCPU, 16GB RAM)
# Configuration: 50 players default, 3500 map, tickrate 30
#===============================================================================

set -euo pipefail

# Configuration
RUST_DIR="${RUST_DIR:-/home/rust/rust_server}"
SERVER_IDENTITY="${SERVER_IDENTITY:-main}"

# Server settings (override via environment variables)
SERVER_HOSTNAME="${SERVER_HOSTNAME:-Rust Server [Vanilla]}"
SERVER_DESCRIPTION="${SERVER_DESCRIPTION:-Hetzner Cloud Rust Server}"
SERVER_PORT="${SERVER_PORT:-28015}"
SERVER_QUERYPORT="${SERVER_QUERYPORT:-28082}"
SERVER_MAXPLAYERS="${SERVER_MAXPLAYERS:-50}"
SERVER_WORLDSIZE="${SERVER_WORLDSIZE:-3500}"
SERVER_SEED="${SERVER_SEED:-12345}"
SERVER_TICKRATE="${SERVER_TICKRATE:-30}"
SERVER_SAVEINTERVAL="${SERVER_SAVEINTERVAL:-300}"

# RCON settings
RCON_PORT="${RCON_PORT:-28016}"
RCON_PASSWORD="${RCON_PASSWORD:-changeme}"
RCON_WEB="${RCON_WEB:-1}"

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
    log_error "Run install.sh first"
    exit 1
fi

if [[ ! -f "${RUST_DIR}/RustDedicated" ]]; then
    log_error "RustDedicated binary not found"
    log_error "Run install.sh to install the server"
    exit 1
fi

if [[ "${RCON_PASSWORD}" == "changeme" ]]; then
    log_warn "=========================================="
    log_warn "WARNING: Using default RCON password!"
    log_warn "Set RCON_PASSWORD environment variable"
    log_warn "=========================================="
fi

#-------------------------------------------------------------------------------
# Display configuration
#-------------------------------------------------------------------------------
log_info "Starting Rust Dedicated Server..."
log_info "  Hostname: ${SERVER_HOSTNAME}"
log_info "  Max Players: ${SERVER_MAXPLAYERS}"
log_info "  World Size: ${SERVER_WORLDSIZE}"
log_info "  Seed: ${SERVER_SEED}"
log_info "  Tickrate: ${SERVER_TICKRATE}"
log_info "  Save Interval: ${SERVER_SAVEINTERVAL}s"
log_info "  Game Port: ${SERVER_PORT}/UDP"
log_info "  Query Port: ${SERVER_QUERYPORT}/UDP"
log_info "  RCON Port: ${RCON_PORT}/TCP (WebRCON: ${RCON_WEB})"

#-------------------------------------------------------------------------------
# Set library path for plugins
#-------------------------------------------------------------------------------
export LD_LIBRARY_PATH="${LD_LIBRARY_PATH:-}:${RUST_DIR}/RustDedicated_Data/Plugins/x86_64"

#-------------------------------------------------------------------------------
# Start server
#-------------------------------------------------------------------------------
cd "${RUST_DIR}"

exec ./RustDedicated \
    -batchmode \
    -nographics \
    -silent-crashes \
    +server.hostname "${SERVER_HOSTNAME}" \
    +server.description "${SERVER_DESCRIPTION}" \
    +server.port "${SERVER_PORT}" \
    +server.queryport "${SERVER_QUERYPORT}" \
    +server.maxplayers "${SERVER_MAXPLAYERS}" \
    +server.worldsize "${SERVER_WORLDSIZE}" \
    +server.seed "${SERVER_SEED}" \
    +server.tickrate "${SERVER_TICKRATE}" \
    +server.saveinterval "${SERVER_SAVEINTERVAL}" \
    +server.identity "${SERVER_IDENTITY}" \
    +server.secure 1 \
    +rcon.port "${RCON_PORT}" \
    +rcon.password "${RCON_PASSWORD}" \
    +rcon.web "${RCON_WEB}"
