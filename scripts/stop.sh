#!/bin/bash
#===============================================================================
# Rust Dedicated Server Stop Script
# Graceful shutdown via RCON with fallback to SIGTERM
#===============================================================================

set -euo pipefail

# RCON settings (should match start.sh)
RCON_HOST="${RCON_HOST:-127.0.0.1}"
RCON_PORT="${RCON_PORT:-28016}"
RCON_PASSWORD="${RCON_PASSWORD:-changeme}"

# Shutdown timing
WARN_TIME="${WARN_TIME:-10}"  # Seconds to warn before shutdown

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() { echo -e "${GREEN}[INFO]${NC} $(date '+%Y-%m-%d %H:%M:%S') - $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $(date '+%Y-%m-%d %H:%M:%S') - $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $(date '+%Y-%m-%d %H:%M:%S') - $1"; }

#-------------------------------------------------------------------------------
# Send RCON command via WebRCON
#-------------------------------------------------------------------------------
send_rcon() {
    local command="$1"
    
    if command -v curl &>/dev/null; then
        # WebRCON format
        curl -s -X POST \
            -H "Content-Type: application/json" \
            -d "{\"Identifier\":1,\"Message\":\"${command}\",\"Name\":\"WebRcon\"}" \
            "http://${RCON_HOST}:${RCON_PORT}/${RCON_PASSWORD}" \
            --connect-timeout 5 \
            2>/dev/null || return 1
        return 0
    fi
    
    log_warn "curl not found, cannot send RCON commands"
    return 1
}

#-------------------------------------------------------------------------------
# Check if server is running
#-------------------------------------------------------------------------------
is_server_running() {
    pgrep -f "RustDedicated" > /dev/null 2>&1
}

#-------------------------------------------------------------------------------
# Graceful shutdown sequence
#-------------------------------------------------------------------------------
if ! is_server_running; then
    log_info "Server is not running"
    exit 0
fi

log_info "Initiating graceful shutdown..."

# Notify players
if [[ "${WARN_TIME}" -gt 0 ]]; then
    log_info "Notifying players of shutdown..."
    send_rcon "say Server shutting down in ${WARN_TIME} seconds..." || true
    
    if [[ "${WARN_TIME}" -ge 10 ]]; then
        sleep $((WARN_TIME - 5))
        send_rcon "say Server shutting down in 5 seconds..." || true
        sleep 5
    else
        sleep "${WARN_TIME}"
    fi
fi

# Save the world
log_info "Saving world data..."
send_rcon "server.save" || true
sleep 3

# Quit the server
log_info "Sending quit command..."
send_rcon "quit" || true

# Wait for process to end
log_info "Waiting for server to stop..."
for i in {1..10}; do
    if ! is_server_running; then
        log_info "Server stopped gracefully"
        exit 0
    fi
    sleep 1
done

# Server still running, try SIGTERM
RUST_PID=$(pgrep -f "RustDedicated" || true)
if [[ -n "${RUST_PID}" ]]; then
    log_warn "Server still running (PID: ${RUST_PID}), sending SIGTERM..."
    kill -TERM "${RUST_PID}" 2>/dev/null || true
    
    # Wait for SIGTERM
    for i in {1..10}; do
        if ! is_server_running; then
            log_info "Server stopped after SIGTERM"
            exit 0
        fi
        sleep 1
    done
    
    # Final resort: SIGKILL
    if is_server_running; then
        log_warn "Forcing kill with SIGKILL..."
        kill -KILL "${RUST_PID}" 2>/dev/null || true
    fi
fi

log_info "Server stopped"
