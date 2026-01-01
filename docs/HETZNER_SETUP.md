# Hetzner Cloud Setup Guide

Complete guide for deploying a Rust dedicated server on Hetzner Cloud.

## Server Specifications

| Resource | Value |
|----------|-------|
| Type | CPX41 (AMD EPYC) |
| vCPUs | 8 |
| RAM | 16 GB |
| Storage | 240 GB NVMe |
| Traffic | 20 TB included |
| Cost | ~$25/month |

## Datacenter Locations

| Code | Location | Best For |
|------|----------|----------|
| `ash` | Ashburn, VA | US East Coast |
| `hil` | Hillsboro, OR | US West Coast |
| `fsn1` | Falkenstein | EU Central |
| `nbg1` | Nuremberg | EU Central |
| `hel1` | Helsinki | EU/Russia |

---

## Option A: Terraform (Recommended)

### Prerequisites

1. [Terraform](https://terraform.io/downloads) v1.0+
2. Hetzner Cloud account with API token

### Step 1: Get API Token

1. Go to https://console.hetzner.cloud/
2. Create or select a project
3. Go to **Security** → **API Tokens**
4. Click **Generate API Token**
5. Give it a name and select **Read & Write**
6. Copy the token (you won't see it again!)

### Step 2: Configure Terraform

```bash
cd infrastructure

# Copy example config
cp terraform.tfvars.example terraform.tfvars

# Edit with your values
nano terraform.tfvars
```

Required values in `terraform.tfvars`:

```hcl
# Your Hetzner API token
hcloud_token = "your-token-here"

# Your SSH public key (cat ~/.ssh/id_rsa.pub)
ssh_public_key = "ssh-rsa AAAA..."

# RCON password (min 8 characters)
rcon_password = "YourSecurePassword123!"

# IMPORTANT: Restrict to your IP
admin_ips = ["YOUR_IP/32"]
```

### Step 3: Deploy

```bash
# Initialize Terraform
terraform init

# Preview changes
terraform plan

# Deploy (type 'yes' to confirm)
terraform apply
```

### Step 4: Connect and Install

```bash
# Get connection info
terraform output

# SSH into server
ssh root@$(terraform output -raw server_ip)

# On the server: Clone repo and install
git clone <your-repo-url> ~/rust-server
sudo ~/rust-server/scripts/install.sh

# Set RCON password
export RCON_PASSWORD="your-password"

# Start server
sudo systemctl start rust-server
```

---

## Option B: hcloud CLI (Quick Setup)

### Install hcloud CLI

**macOS:**
```bash
brew install hcloud
```

**Linux:**
```bash
curl -fsSL https://apt.hetzner.cloud/gpg.key | sudo gpg --dearmor -o /usr/share/keyrings/hetzner-cloud-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hetzner-cloud-archive-keyring.gpg] https://apt.hetzner.cloud/deb stable main" | sudo tee /etc/apt/sources.list.d/hetzner-cloud.list
sudo apt update && sudo apt install hcloud-cli
```

### Authenticate

```bash
# Create context (paste token when prompted)
hcloud context create rust-server
```

### Create Server

```bash
# Set your IP for security (optional but recommended)
export ADMIN_IP="YOUR_IP_HERE"

# Create everything
./scripts/hcloud-setup.sh create
```

This creates:
- SSH key in Hetzner
- Firewall with proper rules
- CPX41 server with Ubuntu 24.04

### Connect and Install

```bash
# SSH into server
./scripts/hcloud-setup.sh ssh

# Or manually
ssh root@<server-ip>

# Install Rust server
git clone <your-repo-url> ~/rust-server
sudo ~/rust-server/scripts/install.sh
sudo systemctl start rust-server
```

---

## Option C: Web Console (Manual)

### 1. Create Account
1. Go to https://console.hetzner.cloud/
2. Sign up and verify email
3. Add payment method

### 2. Create Project
1. Click **New Project**
2. Name: `rust-server`

### 3. Create Server
1. Click **Add Server**
2. **Location**: `ash` (or closest to players)
3. **Image**: Ubuntu 24.04
4. **Type**: CPX41
5. **Networking**: Public IPv4 ✓, Public IPv6 ✓
6. **SSH Key**: Add your public key
7. **Name**: `rust-01`
8. Click **Create & Buy Now**

### 4. Create Firewall
1. Go to **Firewalls** → **Create Firewall**
2. Name: `rust-firewall`
3. Add inbound rules:

| Port | Protocol | Source | Purpose |
|------|----------|--------|---------|
| 22 | TCP | Your IP | SSH |
| 28015 | TCP | Any | Game |
| 28015 | UDP | Any | Game |
| 28016 | TCP | Your IP | RCON |
| 28082 | UDP | Any | Steam Query |

4. Apply to `rust-01`

---

## Post-Installation

### Server Management

```bash
# Start server
sudo systemctl start rust-server

# Stop server
sudo systemctl stop rust-server

# Restart server
sudo systemctl restart rust-server

# View logs
journalctl -u rust-server -f

# Check status
sudo systemctl status rust-server
```

### RCON Access

Use WebRCON: https://facepunch.github.io/webrcon/

- **Host**: Your server IP
- **Port**: 28016
- **Password**: Your RCON password

### Update Server

```bash
sudo ./scripts/update.sh
```

### Backup

```bash
./scripts/backup.sh
```

### Wipe Server

```bash
# Map wipe (keeps blueprints)
sudo ./scripts/wipe.sh map

# Full wipe
sudo ./scripts/wipe.sh full
```

---

## Scaling

| Players | Server Type | vCPU | RAM | Cost |
|---------|-------------|------|-----|------|
| 25-50 | CPX41 | 8 | 16GB | $25 |
| 50-100 | CPX51 | 16 | 32GB | $50 |
| 100+ | AX41 (Dedicated) | Ryzen 5 | 64GB | $45 |

### Upgrade via CLI

```bash
hcloud server change-type rust-01 --type cpx51
```

### Upgrade via Terraform

Edit `terraform.tfvars`:
```hcl
server_type = "cpx51"
```

Then apply:
```bash
terraform apply
```

---

## Troubleshooting

### Can't Connect to Server

```bash
# Check server is running
sudo systemctl status rust-server

# Check ports
ss -tulnp | grep -E '28015|28016|28082'

# Check firewall in Hetzner console
```

### Server Crashes

```bash
# Check logs
journalctl -u rust-server -n 200

# Check memory
free -h

# Add swap if needed
sudo fallocate -l 4G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
```

### Oxide Plugins Not Loading

```bash
# Check permissions
ls -la ~/rust_server/oxide/plugins/

# Fix ownership
sudo chown -R rust:rust ~/rust_server/oxide/
```

---

## Cost Breakdown

| Item | Monthly |
|------|---------|
| CPX41 Server | ~$25 |
| Backups (optional, 20%) | ~$5 |
| **Total** | **$25-30** |

Hetzner bills hourly. Delete server when not using to save money.

---

## Security Checklist

- [ ] Restrict SSH to admin IPs only
- [ ] Restrict RCON to admin IPs only
- [ ] Use strong RCON password (12+ characters)
- [ ] Run server as non-root user (`rust`)
- [ ] Keep system updated (`apt upgrade`)
- [ ] Enable automatic security updates
- [ ] Regular backups

---

## Quick Reference

### Environment Variables

```bash
export SERVER_HOSTNAME="My Rust Server"
export SERVER_MAXPLAYERS=50
export SERVER_WORLDSIZE=3500
export SERVER_SEED=12345
export RCON_PASSWORD="your-secure-password"
```

### Ports

| Port | Protocol | Purpose |
|------|----------|---------|
| 28015 | TCP/UDP | Game clients |
| 28016 | TCP | RCON console |
| 28082 | UDP | Steam Query |
| 22 | TCP | SSH |

### Useful Commands

```bash
# Server IP
curl -s ifconfig.me

# Disk usage
df -h

# Memory usage
free -h

# CPU usage
htop

# Network connections
ss -tulnp
```
