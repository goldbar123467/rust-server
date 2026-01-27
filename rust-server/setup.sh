#!/bin/bash
#===============================================================================
# Rust Server One-Command Setup
# Run this on a fresh Hetzner/Ubuntu server to get everything running
#
# Usage:
#   curl -sL https://raw.githubusercontent.com/goldbar123467/rust-server/main/rust-server/setup.sh | sudo bash
#   OR
#   git clone git@github.com:goldbar123467/rust-server.git && cd rust-server/rust-server && sudo ./setup.sh
#===============================================================================

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# Configuration - EDIT THESE
OWNER_STEAM_ID="${OWNER_STEAM_ID:-76561198983193358}"
RCON_PASSWORD="${RCON_PASSWORD:-ChangeMe123!}"
SERVER_NAME="${SERVER_NAME:-Rusty Veterans | Vanilla | Monthly | Active Admins}"
SERVER_DESCRIPTION="${SERVER_DESCRIPTION:-Classic Rust experience. No pay-to-win. Active admins. Monthly wipes.}"
WORLD_SIZE="${WORLD_SIZE:-4000}"
MAX_PLAYERS="${MAX_PLAYERS:-100}"
SERVER_SEED="${SERVER_SEED:-48271}"

#-------------------------------------------------------------------------------
# Banner
#-------------------------------------------------------------------------------
echo -e "${CYAN}"
echo "╔═══════════════════════════════════════════════════════════════╗"
echo "║          Rust Dedicated Server - One Command Setup            ║"
echo "╚═══════════════════════════════════════════════════════════════╝"
echo -e "${NC}"

#-------------------------------------------------------------------------------
# Pre-flight checks
#-------------------------------------------------------------------------------
if [[ $EUID -ne 0 ]]; then
    log_error "This script must be run as root (use sudo)"
    exit 1
fi

# Detect script location or download
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}" 2>/dev/null)" && pwd 2>/dev/null || echo "/tmp")"
if [[ ! -f "${SCRIPT_DIR}/scripts/install.sh" ]]; then
    log_info "Cloning repository..."
    cd /opt
    git clone https://github.com/goldbar123467/rust-server.git rust-server 2>/dev/null || true
    SCRIPT_DIR="/opt/rust-server/rust-server"
fi

#-------------------------------------------------------------------------------
# Run installation
#-------------------------------------------------------------------------------
log_info "Running installation script..."
cd "${SCRIPT_DIR}"
./scripts/install.sh

#-------------------------------------------------------------------------------
# Configure server
#-------------------------------------------------------------------------------
log_info "Configuring server..."

# Add owner as admin
mkdir -p /home/rust/rust_server/server/main/cfg
cat > /home/rust/rust_server/server/main/cfg/users.cfg << EOF
ownerid ${OWNER_STEAM_ID} "Owner" "Server Owner"
EOF

# Update systemd service with config
cat > /etc/systemd/system/rust-server.service << EOF
[Unit]
Description=Rust Dedicated Server
After=network.target

[Service]
Type=simple
User=rust
Group=rust
WorkingDirectory=/home/rust/rust_server
ExecStart=/home/rust/start.sh
ExecStop=/home/rust/stop.sh
Restart=on-failure
RestartSec=30
TimeoutStartSec=600
TimeoutStopSec=120

LimitNOFILE=100000
LimitNPROC=100000

Environment="LD_LIBRARY_PATH=/home/rust/rust_server/RustDedicated_Data/Plugins/x86_64"
Environment="SERVER_HOSTNAME=${SERVER_NAME}"
Environment="SERVER_DESCRIPTION=${SERVER_DESCRIPTION}"
Environment="SERVER_MAXPLAYERS=${MAX_PLAYERS}"
Environment="SERVER_WORLDSIZE=${WORLD_SIZE}"
Environment="SERVER_SEED=${SERVER_SEED}"
Environment="SERVER_TICKRATE=30"
Environment="SERVER_SAVEINTERVAL=300"
Environment="SERVER_PORT=28015"
Environment="SERVER_QUERYPORT=28082"
Environment="RCON_PORT=28016"
Environment="RCON_PASSWORD=${RCON_PASSWORD}"
Environment="RCON_WEB=1"

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
chown -R rust:rust /home/rust/

#-------------------------------------------------------------------------------
# Start server
#-------------------------------------------------------------------------------
log_info "Starting Rust server..."
systemctl enable rust-server
systemctl start rust-server

#-------------------------------------------------------------------------------
# Done
#-------------------------------------------------------------------------------
echo ""
echo -e "${GREEN}╔═══════════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║                    Setup Complete!                            ║${NC}"
echo -e "${GREEN}╚═══════════════════════════════════════════════════════════════╝${NC}"
echo ""
echo "Server Name: ${SERVER_NAME}"
echo "World Size:  ${WORLD_SIZE}"
echo "Max Players: ${MAX_PLAYERS}"
echo "Owner Steam: ${OWNER_STEAM_ID}"
echo ""
echo "Commands:"
echo "  sudo systemctl status rust-server   # Check status"
echo "  sudo journalctl -u rust-server -f   # Watch logs"
echo "  sudo systemctl restart rust-server  # Restart"
echo ""
echo "Connect in Rust (F1 console):"
SERVER_IP=$(curl -s ifconfig.me 2>/dev/null || echo "YOUR_SERVER_IP")
echo "  client.connect ${SERVER_IP}:28015"
echo ""
echo "WebRCON: https://facepunch.github.io/webrcon/"
echo "  IP: ${SERVER_IP}"
echo "  Port: 28016"
echo "  Password: ${RCON_PASSWORD}"
echo ""
log_warn "First startup takes 5-15 minutes for world generation!"
echo ""
