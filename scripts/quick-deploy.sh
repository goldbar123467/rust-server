#!/bin/bash
#===============================================================================
# Rust Server Quick Deploy Script
# One-command deployment for Hetzner Cloud
# Supports both Terraform and hcloud CLI methods
#===============================================================================

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }
log_step() { echo -e "${BLUE}[STEP]${NC} $1"; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "${SCRIPT_DIR}")"
INFRA_DIR="${PROJECT_DIR}/infrastructure"

#-------------------------------------------------------------------------------
# Banner
#-------------------------------------------------------------------------------
show_banner() {
    echo -e "${CYAN}"
    echo "╔═══════════════════════════════════════════════════════════════╗"
    echo "║           Rust Dedicated Server - Quick Deploy                ║"
    echo "║                   Hetzner Cloud CPX41                         ║"
    echo "║              8 vCPU | 16GB RAM | ~\$25/month                   ║"
    echo "╚═══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

#-------------------------------------------------------------------------------
# Check prerequisites
#-------------------------------------------------------------------------------
check_prerequisites() {
    log_step "Checking prerequisites..."
    
    HAS_TERRAFORM=false
    HAS_HCLOUD=false
    
    if command -v terraform &>/dev/null; then
        HAS_TERRAFORM=true
        log_info "Terraform found: $(terraform version -json 2>/dev/null | jq -r '.terraform_version' 2>/dev/null || terraform version | head -1)"
    fi
    
    if command -v hcloud &>/dev/null; then
        HAS_HCLOUD=true
        log_info "hcloud CLI found: $(hcloud version 2>/dev/null || echo 'installed')"
    fi
    
    if [[ "${HAS_TERRAFORM}" == "false" && "${HAS_HCLOUD}" == "false" ]]; then
        log_error "Neither Terraform nor hcloud CLI found!"
        echo ""
        echo "Install one of the following:"
        echo ""
        echo "  Terraform (recommended):"
        echo "    https://terraform.io/downloads"
        echo ""
        echo "  hcloud CLI:"
        echo "    macOS: brew install hcloud"
        echo "    Linux: See docs/HETZNER_SETUP.md"
        echo ""
        exit 1
    fi
    
    # Check for SSH key
    SSH_KEY_PATH=""
    for key in ~/.ssh/id_ed25519.pub ~/.ssh/id_rsa.pub; do
        if [[ -f "${key}" ]]; then
            SSH_KEY_PATH="${key}"
            break
        fi
    done
    
    if [[ -z "${SSH_KEY_PATH}" ]]; then
        log_warn "No SSH public key found in ~/.ssh/"
        echo ""
        read -p "Generate a new SSH key? [Y/n] " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Nn]$ ]]; then
            ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519 -N ""
            SSH_KEY_PATH=~/.ssh/id_ed25519.pub
            log_info "SSH key generated: ${SSH_KEY_PATH}"
        else
            log_error "SSH key required for deployment"
            exit 1
        fi
    else
        log_info "SSH key found: ${SSH_KEY_PATH}"
    fi
}

#-------------------------------------------------------------------------------
# Collect configuration
#-------------------------------------------------------------------------------
collect_config() {
    log_step "Collecting configuration..."
    echo ""
    
    # API Token
    echo -e "${YELLOW}Hetzner Cloud API Token${NC}"
    echo "Get from: https://console.hetzner.cloud/ → Project → Security → API Tokens"
    read -sp "Enter API token: " HCLOUD_TOKEN
    echo ""
    
    if [[ -z "${HCLOUD_TOKEN}" ]]; then
        log_error "API token is required"
        exit 1
    fi
    
    # RCON Password
    echo ""
    echo -e "${YELLOW}RCON Password${NC} (for remote server administration)"
    while true; do
        read -sp "Enter RCON password (min 8 chars): " RCON_PASSWORD
        echo ""
        if [[ ${#RCON_PASSWORD} -ge 8 ]]; then
            break
        fi
        log_warn "Password must be at least 8 characters"
    done
    
    # Location
    echo ""
    echo -e "${YELLOW}Datacenter Location${NC}"
    echo "  ash  - Ashburn, VA (US East) - Best for US East Coast"
    echo "  hil  - Hillsboro, OR (US West) - Best for US West Coast"
    echo "  fsn1 - Falkenstein (EU Central)"
    echo "  nbg1 - Nuremberg (EU Central)"
    echo "  hel1 - Helsinki (EU/Russia)"
    read -p "Enter location [ash]: " LOCATION
    LOCATION="${LOCATION:-ash}"
    
    # Server name
    echo ""
    read -p "Server hostname [Rust Server]: " SERVER_HOSTNAME
    SERVER_HOSTNAME="${SERVER_HOSTNAME:-Rust Server}"
    
    # Admin IP (optional)
    echo ""
    echo -e "${YELLOW}Admin IP Restriction${NC} (optional but recommended)"
    echo "Restricts SSH and RCON access to your IP only"
    read -p "Enter your IP (leave blank for open access): " ADMIN_IP
    
    # Read SSH key
    SSH_PUBLIC_KEY=$(cat "${SSH_KEY_PATH}")
}

#-------------------------------------------------------------------------------
# Deploy with Terraform
#-------------------------------------------------------------------------------
deploy_terraform() {
    log_step "Deploying with Terraform..."
    
    cd "${INFRA_DIR}"
    
    # Create terraform.tfvars
    cat > terraform.tfvars << EOF
# Generated by quick-deploy.sh on $(date)
# WARNING: Contains sensitive data - do not commit to git!

hcloud_token   = "${HCLOUD_TOKEN}"
ssh_public_key = "${SSH_PUBLIC_KEY}"
rcon_password  = "${RCON_PASSWORD}"
location       = "${LOCATION}"
server_hostname = "${SERVER_HOSTNAME}"
EOF

    if [[ -n "${ADMIN_IP}" ]]; then
        echo "admin_ips = [\"${ADMIN_IP}/32\"]" >> terraform.tfvars
    fi
    
    log_info "Created terraform.tfvars"
    
    # Initialize and apply
    log_info "Initializing Terraform..."
    terraform init
    
    log_info "Planning deployment..."
    terraform plan -out=tfplan
    
    echo ""
    read -p "Apply this plan? [y/N] " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        terraform apply tfplan
        rm -f tfplan
        
        echo ""
        log_info "Deployment complete!"
        echo ""
        terraform output
    else
        rm -f tfplan
        log_warn "Deployment cancelled"
        exit 0
    fi
}

#-------------------------------------------------------------------------------
# Deploy with hcloud CLI
#-------------------------------------------------------------------------------
deploy_hcloud() {
    log_step "Deploying with hcloud CLI..."
    
    # Create/switch context
    echo "${HCLOUD_TOKEN}" | hcloud context create rust-server 2>/dev/null || \
        hcloud context use rust-server 2>/dev/null || true
    
    # Export for hcloud-setup.sh
    export ADMIN_IP="${ADMIN_IP}"
    export LOCATION="${LOCATION}"
    
    # Run hcloud setup
    "${SCRIPT_DIR}/hcloud-setup.sh" create
}

#-------------------------------------------------------------------------------
# Show next steps
#-------------------------------------------------------------------------------
show_next_steps() {
    echo ""
    echo -e "${CYAN}╔═══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║                        Next Steps                             ║${NC}"
    echo -e "${CYAN}╚═══════════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo "1. SSH into your server:"
    echo "   ssh root@<SERVER_IP>"
    echo ""
    echo "2. Clone this repo on the server:"
    echo "   git clone <your-repo-url> ~/rust-server"
    echo ""
    echo "3. Run the installation script:"
    echo "   sudo ~/rust-server/scripts/install.sh"
    echo ""
    echo "4. Set your RCON password and start the server:"
    echo "   export RCON_PASSWORD='${RCON_PASSWORD}'"
    echo "   sudo systemctl start rust-server"
    echo ""
    echo "5. Connect in Rust (press F1):"
    echo "   client.connect <SERVER_IP>:28015"
    echo ""
    echo "For RCON access, use WebRCON:"
    echo "   https://facepunch.github.io/webrcon/"
    echo ""
}

#-------------------------------------------------------------------------------
# Main
#-------------------------------------------------------------------------------
main() {
    show_banner
    check_prerequisites
    collect_config
    
    echo ""
    if [[ "${HAS_TERRAFORM}" == "true" ]]; then
        echo "Deployment method: Terraform (recommended)"
        deploy_terraform
    else
        echo "Deployment method: hcloud CLI"
        deploy_hcloud
    fi
    
    show_next_steps
}

# Run
main "$@"
