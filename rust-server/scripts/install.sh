#!/bin/bash
#===============================================================================
# Rust Dedicated Server Installation Script
# Target: Ubuntu 24.04 on Hetzner Cloud CPX41
# Installs: SteamCMD, Rust Dedicated Server, Oxide/uMod
#===============================================================================

set -euo pipefail

# Configuration
STEAMCMD_DIR="/home/rust/steamcmd"
RUST_DIR="/home/rust/rust_server"
OXIDE_URL="https://umod.org/games/rust/download"
STEAM_USER="anonymous"
RUST_USER="rust"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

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

log_info "Starting Rust Dedicated Server installation..."
log_info "Target: Hetzner Cloud CPX41 / Ubuntu 24.04"
log_info "SteamCMD: ${STEAMCMD_DIR}"
log_info "Rust Server: ${RUST_DIR}"

#-------------------------------------------------------------------------------
# Step 1: Update system packages
#-------------------------------------------------------------------------------
log_info "Updating system packages..."
apt-get update
apt-get upgrade -y

#-------------------------------------------------------------------------------
# Step 2: Install dependencies
#-------------------------------------------------------------------------------
log_info "Installing dependencies..."
dpkg --add-architecture i386
apt-get update
apt-get install -y \
    lib32gcc-s1 \
    lib32stdc++6 \
    libsdl2-2.0-0:i386 \
    curl \
    wget \
    tar \
    unzip \
    screen \
    htop \
    iotop \
    net-tools \
    ca-certificates \
    git

#-------------------------------------------------------------------------------
# Step 3: Create rust user for running the server
#-------------------------------------------------------------------------------
log_info "Creating rust user..."
if ! id "${RUST_USER}" &>/dev/null; then
    useradd -m -s /bin/bash "${RUST_USER}"
    # Add to sudo group for convenience
    usermod -aG sudo "${RUST_USER}"
    log_info "User '${RUST_USER}' created"
else
    log_warn "User '${RUST_USER}' already exists"
fi

#-------------------------------------------------------------------------------
# Step 4: Create swap file (4GB) for stability
#-------------------------------------------------------------------------------
log_info "Setting up swap file..."
if [[ ! -f /swapfile ]]; then
    fallocate -l 4G /swapfile
    chmod 600 /swapfile
    mkswap /swapfile
    swapon /swapfile
    echo '/swapfile none swap sw 0 0' >> /etc/fstab
    log_info "4GB swap file created"
else
    log_warn "Swap file already exists"
fi

#-------------------------------------------------------------------------------
# Step 5: Install SteamCMD
#-------------------------------------------------------------------------------
log_info "Installing SteamCMD..."
mkdir -p "${STEAMCMD_DIR}"
cd "${STEAMCMD_DIR}"

if [[ ! -f "${STEAMCMD_DIR}/steamcmd.sh" ]]; then
    curl -sqL "https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz" | tar zxvf -
    log_info "SteamCMD installed"
else
    log_warn "SteamCMD already installed"
fi

chown -R "${RUST_USER}:${RUST_USER}" "${STEAMCMD_DIR}"

#-------------------------------------------------------------------------------
# Step 6: Install Rust Dedicated Server
#-------------------------------------------------------------------------------
log_info "Installing Rust Dedicated Server (this may take a while)..."
mkdir -p "${RUST_DIR}"

sudo -u "${RUST_USER}" "${STEAMCMD_DIR}/steamcmd.sh" \
    +force_install_dir "${RUST_DIR}" \
    +login "${STEAM_USER}" \
    +app_update 258550 validate \
    +quit

chown -R "${RUST_USER}:${RUST_USER}" "${RUST_DIR}"
log_info "Rust Dedicated Server installed"

#-------------------------------------------------------------------------------
# Step 7: Install Oxide/uMod
#-------------------------------------------------------------------------------
log_info "Installing Oxide/uMod..."
cd "${RUST_DIR}"

# Download latest Oxide
OXIDE_ZIP="/tmp/oxide.zip"
wget -O "${OXIDE_ZIP}" "${OXIDE_URL}"

# Extract Oxide (overwrites managed DLLs)
unzip -o "${OXIDE_ZIP}" -d "${RUST_DIR}"
rm -f "${OXIDE_ZIP}"

chown -R "${RUST_USER}:${RUST_USER}" "${RUST_DIR}"
log_info "Oxide/uMod installed"

#-------------------------------------------------------------------------------
# Step 8: Create directories for server data
#-------------------------------------------------------------------------------
log_info "Creating server directories..."
mkdir -p "${RUST_DIR}/server/main/cfg"
mkdir -p "${RUST_DIR}/oxide/config"
mkdir -p "${RUST_DIR}/oxide/data"
mkdir -p "${RUST_DIR}/oxide/plugins"
mkdir -p "${RUST_DIR}/oxide/logs"

# Copy config files if they exist in the repo
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "${SCRIPT_DIR}")"

if [[ -d "${PROJECT_DIR}/server/cfg" ]]; then
    cp -r "${PROJECT_DIR}/server/cfg/"* "${RUST_DIR}/server/main/cfg/" 2>/dev/null || true
    log_info "Copied server config files"
fi

if [[ -d "${PROJECT_DIR}/oxide/config" ]]; then
    cp -r "${PROJECT_DIR}/oxide/config/"* "${RUST_DIR}/oxide/config/" 2>/dev/null || true
    log_info "Copied Oxide config files"
fi

chown -R "${RUST_USER}:${RUST_USER}" "${RUST_DIR}"

#-------------------------------------------------------------------------------
# Step 9: Create systemd service
#-------------------------------------------------------------------------------
log_info "Creating systemd service..."
cat > /etc/systemd/system/rust-server.service << EOF
[Unit]
Description=Rust Dedicated Server
After=network.target

[Service]
Type=simple
User=${RUST_USER}
Group=${RUST_USER}
WorkingDirectory=${RUST_DIR}
ExecStart=/home/rust/start.sh
ExecStop=/home/rust/stop.sh
Restart=on-failure
RestartSec=30
TimeoutStartSec=300
TimeoutStopSec=60

# Resource limits
LimitNOFILE=100000
LimitNPROC=100000

# Environment
Environment="LD_LIBRARY_PATH=${RUST_DIR}/RustDedicated_Data/Plugins/x86_64"

[Install]
WantedBy=multi-user.target
EOF

# Copy start/stop scripts to rust home
cp "${PROJECT_DIR}/scripts/start.sh" "/home/rust/start.sh"
cp "${PROJECT_DIR}/scripts/stop.sh" "/home/rust/stop.sh"
chmod +x /home/rust/start.sh /home/rust/stop.sh
chown "${RUST_USER}:${RUST_USER}" /home/rust/start.sh /home/rust/stop.sh

systemctl daemon-reload
systemctl enable rust-server
log_info "Systemd service created and enabled"

#-------------------------------------------------------------------------------
# Step 10: Configure firewall (if ufw is active)
#-------------------------------------------------------------------------------
if command -v ufw &>/dev/null; then
    log_info "Configuring firewall rules..."
    ufw allow 28015/tcp comment "Rust Game Port TCP"
    ufw allow 28015/udp comment "Rust Game Port UDP"
    ufw allow 28016/tcp comment "Rust RCON"
    ufw allow 28082/udp comment "Steam Query Port"
    log_info "Firewall rules added"
else
    log_warn "UFW not installed, skipping firewall configuration"
fi

#-------------------------------------------------------------------------------
# Installation complete
#-------------------------------------------------------------------------------
echo ""
log_info "============================================"
log_info "Rust Dedicated Server installation complete!"
log_info "============================================"
echo ""
log_info "Server location: ${RUST_DIR}"
log_info "SteamCMD location: ${STEAMCMD_DIR}"
log_info "Server user: ${RUST_USER}"
echo ""
log_info "Next steps:"
log_info "  1. Set RCON_PASSWORD environment variable"
log_info "  2. Edit /home/rust/start.sh to customize server settings"
log_info "  3. Start server: sudo systemctl start rust-server"
echo ""
log_info "Monitor with: journalctl -u rust-server -f"
log_info "Check status: sudo systemctl status rust-server"
