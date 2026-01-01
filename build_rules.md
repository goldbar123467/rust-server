# Rust Server Build Rules

## Overview

This document defines the build rules, conventions, and standards for the Rust Dedicated Server infrastructure project targeting **Hetzner Cloud CPX41**.

---

## Target Infrastructure

| Component | Specification |
|-----------|---------------|
| Provider | Hetzner Cloud |
| Server Type | CPX41 (AMD EPYC) |
| vCPUs | 8 |
| RAM | 16 GB |
| Storage | 240 GB NVMe |
| OS | Ubuntu 24.04 LTS |
| Cost | ~$25/month |

---

## Project Structure

```
rust-server/
├── .claude-flow/           # Workflow orchestration
│   ├── workflows/          # Self-loop workflow configs
│   ├── results/            # Build results and reports
│   └── status.json         # Current build status
├── infrastructure/         # Terraform/hcloud configuration
│   ├── main.tf             # Hetzner resources
│   ├── variables.tf        # Input variables
│   ├── outputs.tf          # Connection outputs
│   ├── cloud-init.yaml     # Server bootstrap
│   └── terraform.tfvars.example
├── scripts/                # Automation scripts
│   ├── install.sh          # Full server installation
│   ├── start.sh            # Server startup
│   ├── stop.sh             # Graceful shutdown
│   ├── update.sh           # Update server + Oxide
│   ├── backup.sh           # Backup saves
│   ├── wipe.sh             # Map/BP wipe
│   └── hcloud-setup.sh     # Hetzner CLI automation
├── server/                 # Server configuration
│   └── cfg/
│       ├── server.cfg      # Server settings
│       ├── users.cfg       # Admin/moderator list
│       └── bans.cfg        # Banned players
├── oxide/                  # Oxide/uMod framework
│   ├── config/             # Plugin configurations
│   ├── data/               # Runtime data
│   └── plugins/            # Oxide plugins
├── docs/                   # Documentation
│   ├── HETZNER_SETUP.md    # Hetzner deployment guide
│   └── AWS_SETUP.md        # Legacy AWS guide
├── Makefile                # Common operations
├── README.md               # Project overview
├── build_rules.md          # This file
└── .env.example            # Environment template
```

---

## Build Phases

### Phase 1: Planning (@system-arch)
- [ ] Analyze Hetzner Cloud requirements
- [ ] Design infrastructure architecture
- [ ] Define resource dependencies
- [ ] Create task breakdown

### Phase 2: Infrastructure (@dev)
- [ ] Create Hetzner Terraform provider config
- [ ] Define server resource (CPX41)
- [ ] Configure firewall rules
- [ ] Create cloud-init bootstrap script
- [ ] Define SSH key management
- [ ] Set up outputs for connection info

### Phase 3: Scripts (@dev)
- [ ] Update `install.sh` for Ubuntu 24.04
- [ ] Update `start.sh` with Hetzner paths
- [ ] Create `hcloud-setup.sh` for CLI automation
- [ ] Update `update.sh` for Oxide updates
- [ ] Update `backup.sh` (local + optional S3)
- [ ] Update `wipe.sh` for map/full wipes

### Phase 4: Configuration (@dev)
- [ ] Update `server.cfg` defaults (50 players)
- [ ] Update `Makefile` for Hetzner operations
- [ ] Create `.env.example` template
- [ ] Configure systemd service

### Phase 5: Review (@review)
- [ ] Security audit all scripts
- [ ] Validate no hardcoded secrets
- [ ] Check firewall rules are restrictive
- [ ] Verify RCON is IP-restricted
- [ ] Review file permissions

### Phase 6: Testing (@tester)
- [ ] Shell script syntax validation
- [ ] Terraform fmt and validate
- [ ] Dry-run infrastructure plan
- [ ] Verify all scripts are executable

### Phase 7: Documentation (@docs)
- [ ] Update README.md for Hetzner
- [ ] Create HETZNER_SETUP.md guide
- [ ] Update this build_rules.md
- [ ] Document environment variables

---

## Coding Standards

### Shell Scripts

```bash
#!/bin/bash
set -euo pipefail  # Exit on error, undefined vars, pipe failures

# Script header
# Description: What this script does
# Usage: ./script.sh [args]
# Author: rust-server team

# Constants at top
readonly RUST_DIR="/home/rust/rust_server"
readonly STEAMCMD_DIR="/home/rust/steamcmd"

# Functions before main logic
function log_info() {
    echo "[INFO] $(date '+%Y-%m-%d %H:%M:%S') - $1"
}

function log_error() {
    echo "[ERROR] $(date '+%Y-%m-%d %H:%M:%S') - $1" >&2
}

# Main logic at bottom
main() {
    log_info "Starting..."
    # ...
}

main "$@"
```

### Terraform

```hcl
# Use consistent formatting
terraform fmt -recursive

# Validate before apply
terraform validate

# Always use variables for sensitive data
variable "hcloud_token" {
  description = "Hetzner Cloud API token"
  type        = string
  sensitive   = true
}

# Tag all resources
resource "hcloud_server" "rust" {
  labels = {
    project     = "rust-server"
    environment = "production"
    managed_by  = "terraform"
  }
}
```

### Configuration Files

- Use environment variables for secrets
- Never commit `.env` files (only `.env.example`)
- Use descriptive comments
- Keep defaults safe and conservative

---

## Security Rules

### Mandatory
1. **No hardcoded passwords** - Use environment variables
2. **Restrict SSH access** - Only admin IPs in firewall
3. **Restrict RCON access** - Only admin IPs, strong password
4. **Run as non-root** - Use `rust` user for server process
5. **Keep system updated** - Regular `apt upgrade`

### Firewall Rules

| Port | Protocol | Source | Purpose |
|------|----------|--------|---------|
| 22 | TCP | Admin IPs only | SSH |
| 28015 | TCP/UDP | Any (0.0.0.0/0) | Game traffic |
| 28016 | TCP | Admin IPs only | RCON |
| 28082 | UDP | Any (0.0.0.0/0) | Steam Query |

### Secrets Management

```bash
# Required environment variables
HCLOUD_TOKEN=        # Hetzner API token (never commit)
RCON_PASSWORD=       # RCON access password
SSH_KEY_NAME=        # SSH key name in Hetzner

# Optional
BACKUP_S3_BUCKET=    # S3 bucket for backups
AWS_ACCESS_KEY_ID=   # For S3 backups
AWS_SECRET_ACCESS_KEY=
```

---

## Validation Commands

### Pre-commit Checks

```bash
# Shell script syntax
bash -n scripts/*.sh

# Optional: shellcheck (if installed)
shellcheck scripts/*.sh

# Terraform formatting
cd infrastructure && terraform fmt -check

# Terraform validation
cd infrastructure && terraform validate
```

### Deployment Validation

```bash
# Terraform plan (dry-run)
cd infrastructure && terraform plan

# Test SSH connectivity
ssh -o ConnectTimeout=10 root@SERVER_IP echo "OK"

# Verify server running
ssh root@SERVER_IP "systemctl status rust-server"

# Check ports listening
ssh root@SERVER_IP "ss -tulnp | grep -E '28015|28016|28082'"
```

---

## Self-Loop Workflow

The project uses a self-loop mechanism for automated builds:

### Configuration
- **Max iterations**: 10
- **Timeout**: 60 minutes
- **Status file**: `.claude-flow/status.json`
- **Results**: `.claude-flow/results/`

### Triggers
- Test failure → Retry with fixes
- Review rejection → Address feedback
- Build failure → Debug and retry
- Validation error → Correct and retry

### Workflow Sequence

```
@queen (orchestrate)
    ↓
@system-arch (plan)
    ↓
@dev (implement)
    ↓
@review (audit)
    ↓
@tester (validate)
    ↓
@docs (document)
    ↓
[Success] → Complete
[Failure] → Loop back to @dev
```

---

## Make Targets

```makefile
# Local development
make help              # Show all targets
make validate          # Run all validations
make lint              # Lint scripts and terraform

# Hetzner operations
make hcloud-init       # Initialize hcloud CLI
make hcloud-create     # Create server via CLI
make hcloud-destroy    # Destroy server
make hcloud-ssh        # SSH into server

# Terraform operations
make tf-init           # terraform init
make tf-plan           # terraform plan
make tf-apply          # terraform apply
make tf-destroy        # terraform destroy

# Server operations (run on server)
make install           # Full installation
make start             # Start server
make stop              # Stop server
make restart           # Restart server
make update            # Update server + Oxide
make backup            # Create backup
make wipe-map          # Map wipe only
make wipe-full         # Full wipe
make logs              # Follow server logs
```

---

## Environment Variables

### Required

| Variable | Description | Example |
|----------|-------------|---------|
| `HCLOUD_TOKEN` | Hetzner API token | `abc123...` |
| `RCON_PASSWORD` | RCON access password | `SecurePass123!` |

### Optional

| Variable | Description | Default |
|----------|-------------|---------|
| `SERVER_HOSTNAME` | Server display name | `Rust Server` |
| `SERVER_MAXPLAYERS` | Max player count | `50` |
| `SERVER_WORLDSIZE` | Map size | `3500` |
| `SERVER_SEED` | Map seed | `12345` |
| `SERVER_TICKRATE` | Network tickrate | `30` |
| `HCLOUD_LOCATION` | Datacenter location | `ash` |
| `HCLOUD_SERVER_TYPE` | Server size | `cpx41` |

---

## Scaling Guidelines

| Players | Server Type | vCPU | RAM | Cost |
|---------|-------------|------|-----|------|
| 25-50 | CPX41 | 8 | 16GB | $25 |
| 50-100 | CPX51 | 16 | 32GB | $50 |
| 100+ | AX41 (Dedicated) | Ryzen 5 | 64GB | $45 |

### Scaling Commands

```bash
# Via hcloud CLI
hcloud server change-type rust-01 --type cpx51

# Via Terraform (update variables.tf)
variable "server_type" {
  default = "cpx51"
}
terraform apply
```

---

## Troubleshooting

### Build Failures

```bash
# Check workflow status
cat .claude-flow/status.json

# View self-loop results
cat .claude-flow/results/self-loop-results.json

# Check agent logs
ls -la .claude-flow/results/
```

### Server Issues

```bash
# Check server status
sudo systemctl status rust-server

# View logs
journalctl -u rust-server -n 100

# Check memory
free -h

# Check disk
df -h
```

### Network Issues

```bash
# Verify firewall
hcloud firewall describe rust-firewall

# Check ports
ss -tulnp | grep -E '28015|28016|28082'

# Test connectivity
nc -zv SERVER_IP 28015
```

---

## Version History

| Version | Date | Changes |
|---------|------|---------|
| 1.0.0 | 2026-01-01 | Initial Hetzner Cloud setup |

---

## References

- [Hetzner Cloud Docs](https://docs.hetzner.com/cloud/)
- [hcloud CLI](https://github.com/hetznercloud/cli)
- [Rust Dedicated Server](https://developer.valvesoftware.com/wiki/Rust_Dedicated_Server)
- [Oxide/uMod](https://umod.org/games/rust)
- [Terraform Hetzner Provider](https://registry.terraform.io/providers/hetznercloud/hcloud/latest/docs)
