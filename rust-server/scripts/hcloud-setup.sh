#!/bin/bash
#===============================================================================
# Hetzner Cloud Setup Script
# Automates server creation using hcloud CLI
# Alternative to Terraform for quick deployments
#===============================================================================

set -euo pipefail

# Configuration (override via environment variables)
SERVER_NAME="${SERVER_NAME:-rust-01}"
SERVER_TYPE="${SERVER_TYPE:-cpx41}"
LOCATION="${LOCATION:-ash}"
IMAGE="${IMAGE:-ubuntu-24.04}"
SSH_KEY_NAME="${SSH_KEY_NAME:-rust-server-key}"
FIREWALL_NAME="${FIREWALL_NAME:-rust-firewall}"
ADMIN_IP="${ADMIN_IP:-}"  # Your IP for SSH/RCON restriction

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }
log_step() { echo -e "${BLUE}[STEP]${NC} $1"; }

#-------------------------------------------------------------------------------
# Pre-flight checks
#-------------------------------------------------------------------------------
check_hcloud() {
    if ! command -v hcloud &>/dev/null; then
        log_error "hcloud CLI not found"
        echo ""
        echo "Install hcloud CLI:"
        echo ""
        echo "  macOS:"
        echo "    brew install hcloud"
        echo ""
        echo "  Linux:"
        echo "    curl -fsSL https://apt.hetzner.cloud/gpg.key | sudo gpg --dearmor -o /usr/share/keyrings/hetzner-cloud-archive-keyring.gpg"
        echo "    echo 'deb [signed-by=/usr/share/keyrings/hetzner-cloud-archive-keyring.gpg] https://apt.hetzner.cloud/deb stable main' | sudo tee /etc/apt/sources.list.d/hetzner-cloud.list"
        echo "    sudo apt update && sudo apt install hcloud-cli"
        echo ""
        exit 1
    fi
    log_info "hcloud CLI found: $(hcloud version)"
}

check_context() {
    if ! hcloud context active &>/dev/null; then
        log_error "No hcloud context active"
        echo ""
        echo "Create a context:"
        echo "  1. Get API token from: https://console.hetzner.cloud/"
        echo "     → Project → Security → API Tokens → Generate"
        echo ""
        echo "  2. Create context:"
        echo "     hcloud context create rust-server"
        echo "     (paste token when prompted)"
        echo ""
        exit 1
    fi
    log_info "Active context: $(hcloud context active)"
}

#-------------------------------------------------------------------------------
# Main functions
#-------------------------------------------------------------------------------
create_ssh_key() {
    log_step "Creating SSH key..."
    
    # Check if key already exists
    if hcloud ssh-key describe "${SSH_KEY_NAME}" &>/dev/null; then
        log_warn "SSH key '${SSH_KEY_NAME}' already exists"
        return 0
    fi
    
    # Find local SSH public key
    SSH_PUB_KEY=""
    for key_file in ~/.ssh/id_ed25519.pub ~/.ssh/id_rsa.pub; do
        if [[ -f "${key_file}" ]]; then
            SSH_PUB_KEY="${key_file}"
            break
        fi
    done
    
    if [[ -z "${SSH_PUB_KEY}" ]]; then
        log_error "No SSH public key found in ~/.ssh/"
        log_error "Generate one with: ssh-keygen -t ed25519"
        exit 1
    fi
    
    hcloud ssh-key create --name "${SSH_KEY_NAME}" --public-key-from-file "${SSH_PUB_KEY}"
    log_info "SSH key '${SSH_KEY_NAME}' created from ${SSH_PUB_KEY}"
}

create_firewall() {
    log_step "Creating firewall..."
    
    # Check if firewall already exists
    if hcloud firewall describe "${FIREWALL_NAME}" &>/dev/null; then
        log_warn "Firewall '${FIREWALL_NAME}' already exists"
        return 0
    fi
    
    # Create firewall
    hcloud firewall create --name "${FIREWALL_NAME}"
    
    # Determine SSH/RCON source IPs
    if [[ -n "${ADMIN_IP}" ]]; then
        SSH_SOURCE="${ADMIN_IP}/32"
        RCON_SOURCE="${ADMIN_IP}/32"
        log_info "Restricting SSH/RCON to: ${ADMIN_IP}"
    else
        SSH_SOURCE="0.0.0.0/0"
        RCON_SOURCE="0.0.0.0/0"
        log_warn "SSH/RCON open to all IPs - set ADMIN_IP to restrict"
    fi
    
    # Add rules
    log_info "Adding firewall rules..."
    
    # SSH
    hcloud firewall add-rule "${FIREWALL_NAME}" \
        --direction in --protocol tcp --port 22 \
        --source-ips "${SSH_SOURCE}" \
        --description "SSH"
    
    # Game TCP (IPv4 + IPv6)
    hcloud firewall add-rule "${FIREWALL_NAME}" \
        --direction in --protocol tcp --port 28015 \
        --source-ips 0.0.0.0/0 \
        --description "Game TCP IPv4"
    hcloud firewall add-rule "${FIREWALL_NAME}" \
        --direction in --protocol tcp --port 28015 \
        --source-ips ::/0 \
        --description "Game TCP IPv6"
    
    # Game UDP (IPv4 + IPv6)
    hcloud firewall add-rule "${FIREWALL_NAME}" \
        --direction in --protocol udp --port 28015 \
        --source-ips 0.0.0.0/0 \
        --description "Game UDP IPv4"
    hcloud firewall add-rule "${FIREWALL_NAME}" \
        --direction in --protocol udp --port 28015 \
        --source-ips ::/0 \
        --description "Game UDP IPv6"
    
    # RCON
    hcloud firewall add-rule "${FIREWALL_NAME}" \
        --direction in --protocol tcp --port 28016 \
        --source-ips "${RCON_SOURCE}" \
        --description "RCON"
    
    # Steam Query (IPv4 + IPv6)
    hcloud firewall add-rule "${FIREWALL_NAME}" \
        --direction in --protocol udp --port 28082 \
        --source-ips 0.0.0.0/0 \
        --description "Steam Query IPv4"
    hcloud firewall add-rule "${FIREWALL_NAME}" \
        --direction in --protocol udp --port 28082 \
        --source-ips ::/0 \
        --description "Steam Query IPv6"
    
    log_info "Firewall '${FIREWALL_NAME}' created with rules"
}

create_server() {
    log_step "Creating server..."
    
    # Check if server already exists
    if hcloud server describe "${SERVER_NAME}" &>/dev/null; then
        log_warn "Server '${SERVER_NAME}' already exists"
        SERVER_IP=$(hcloud server describe "${SERVER_NAME}" -o format='{{.PublicNet.IPv4.IP}}')
        log_info "Server IP: ${SERVER_IP}"
        return 0
    fi
    
    # Create server
    hcloud server create \
        --name "${SERVER_NAME}" \
        --type "${SERVER_TYPE}" \
        --image "${IMAGE}" \
        --location "${LOCATION}" \
        --ssh-key "${SSH_KEY_NAME}"
    
    # Get server IP
    SERVER_IP=$(hcloud server describe "${SERVER_NAME}" -o format='{{.PublicNet.IPv4.IP}}')
    log_info "Server '${SERVER_NAME}' created"
    log_info "Server IP: ${SERVER_IP}"
}

apply_firewall() {
    log_step "Applying firewall to server..."
    
    # Check if already applied
    CURRENT_FW=$(hcloud server describe "${SERVER_NAME}" -o format='{{range .PublicNet.Firewalls}}{{.Firewall.Name}}{{end}}' 2>/dev/null || echo "")
    
    if [[ "${CURRENT_FW}" == *"${FIREWALL_NAME}"* ]]; then
        log_warn "Firewall already applied to server"
        return 0
    fi
    
    hcloud firewall apply-to-resource "${FIREWALL_NAME}" \
        --type server \
        --server "${SERVER_NAME}"
    
    log_info "Firewall '${FIREWALL_NAME}' applied to '${SERVER_NAME}'"
}

show_connection_info() {
    SERVER_IP=$(hcloud server describe "${SERVER_NAME}" -o format='{{.PublicNet.IPv4.IP}}')
    
    echo ""
    echo "============================================"
    echo "  Server Created Successfully!"
    echo "============================================"
    echo ""
    echo "Server: ${SERVER_NAME}"
    echo "Type: ${SERVER_TYPE}"
    echo "Location: ${LOCATION}"
    echo "IP: ${SERVER_IP}"
    echo ""
    echo "Connection Commands:"
    echo "  SSH:  ssh root@${SERVER_IP}"
    echo "  Game: client.connect ${SERVER_IP}:28015"
    echo "  RCON: ${SERVER_IP}:28016"
    echo ""
    echo "WebRCON: https://facepunch.github.io/webrcon/#${SERVER_IP}:28016"
    echo ""
    echo "Next Steps:"
    echo "  1. SSH into the server: ssh root@${SERVER_IP}"
    echo "  2. Clone this repo: git clone <repo-url> ~/rust-server"
    echo "  3. Run install: sudo ~/rust-server/scripts/install.sh"
    echo "  4. Set RCON password and start server"
    echo ""
}

destroy_server() {
    log_warn "This will DESTROY the server '${SERVER_NAME}'"
    read -p "Type 'DESTROY' to confirm: " CONFIRM
    
    if [[ "${CONFIRM}" != "DESTROY" ]]; then
        log_error "Cancelled"
        exit 1
    fi
    
    log_step "Destroying server..."
    hcloud server delete "${SERVER_NAME}" || true
    
    log_step "Removing firewall..."
    hcloud firewall delete "${FIREWALL_NAME}" || true
    
    log_info "Server and firewall destroyed"
}

#-------------------------------------------------------------------------------
# Main
#-------------------------------------------------------------------------------
usage() {
    echo "Usage: $0 <command>"
    echo ""
    echo "Commands:"
    echo "  create   - Create server, SSH key, and firewall"
    echo "  destroy  - Destroy server and firewall"
    echo "  status   - Show server status"
    echo "  ssh      - SSH into the server"
    echo ""
    echo "Environment Variables:"
    echo "  SERVER_NAME   - Server name (default: rust-01)"
    echo "  SERVER_TYPE   - Server type (default: cpx41)"
    echo "  LOCATION      - Datacenter (default: ash)"
    echo "  ADMIN_IP      - Your IP for SSH/RCON restriction"
    echo ""
    echo "Locations:"
    echo "  ash  - Ashburn, VA (US East)"
    echo "  hil  - Hillsboro, OR (US West)"
    echo "  fsn1 - Falkenstein (EU)"
    echo "  nbg1 - Nuremberg (EU)"
    echo "  hel1 - Helsinki (EU)"
    exit 1
}

COMMAND="${1:-}"

case "${COMMAND}" in
    create)
        check_hcloud
        check_context
        create_ssh_key
        create_firewall
        create_server
        apply_firewall
        show_connection_info
        ;;
    destroy)
        check_hcloud
        check_context
        destroy_server
        ;;
    status)
        check_hcloud
        check_context
        hcloud server describe "${SERVER_NAME}" || log_error "Server not found"
        ;;
    ssh)
        check_hcloud
        check_context
        SERVER_IP=$(hcloud server describe "${SERVER_NAME}" -o format='{{.PublicNet.IPv4.IP}}')
        exec ssh "root@${SERVER_IP}"
        ;;
    *)
        usage
        ;;
esac
