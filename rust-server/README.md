# Rust Dedicated Server

Production-ready Rust dedicated server infrastructure for **Hetzner Cloud**.

## Quick Start

### Prerequisites

- Hetzner Cloud account ([sign up](https://console.hetzner.cloud/))
- SSH key pair
- Terraform 1.0+ (recommended) or hcloud CLI

### Option 1: Quick Deploy (Recommended)

```bash
make quick-deploy
```

This interactive script will:
- Check prerequisites (Terraform or hcloud CLI)
- Prompt for your Hetzner API token
- Prompt for RCON password and location
- Deploy the server automatically

### Option 2: Manual Configuration

```bash
cd infrastructure
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values
```

### 2. Deploy (Manual)

```bash
terraform init
terraform apply
```

### 3. Install & Start

```bash
# SSH into server
ssh root@$(terraform output -raw server_ip)

# Clone and install
git clone <repo-url> ~/rust-server
sudo ~/rust-server/scripts/install.sh

# Start server
sudo systemctl start rust-server
```

### 4. Connect

```
# In Rust client console (F1)
client.connect <server-ip>:28015
```

---

## Server Specifications

| Resource | CPX41 (Default) | CPX51 (Upgrade) |
|----------|-----------------|-----------------|
| vCPUs | 8 | 16 |
| RAM | 16 GB | 32 GB |
| Storage | 240 GB NVMe | 360 GB NVMe |
| Players | ~50 | ~100 |
| Cost | ~$25/month | ~$50/month |

## Project Structure

```
rust-server/
├── infrastructure/         # Terraform configuration
│   ├── main.tf             # Hetzner resources
│   ├── variables.tf        # Input variables
│   ├── outputs.tf          # Connection outputs
│   ├── cloud-init.yaml     # Server bootstrap
│   └── terraform.tfvars.example
├── scripts/                # Automation scripts
│   ├── install.sh          # Full installation
│   ├── start.sh            # Server startup
│   ├── stop.sh             # Graceful shutdown
│   ├── update.sh           # Update server + Oxide
│   ├── backup.sh           # Backup saves
│   ├── wipe.sh             # Map/BP wipe
│   └── hcloud-setup.sh     # hcloud CLI automation
├── server/                 # Server configuration
│   └── cfg/                # server.cfg, users.cfg, bans.cfg
├── oxide/                  # Oxide/uMod framework
│   ├── config/             # Plugin configurations
│   ├── data/               # Runtime data
│   └── plugins/            # Oxide plugins
├── docs/                   # Documentation
│   ├── HETZNER_SETUP.md    # Detailed Hetzner guide
│   └── AWS_SETUP.md        # Legacy AWS guide
├── Makefile                # Common operations
├── build_rules.md          # Build standards
└── README.md               # This file
```

---

## Configuration

### Server Settings

| Setting | Default | Environment Variable |
|---------|---------|---------------------|
| Hostname | Rust Server | `SERVER_HOSTNAME` |
| Max Players | 50 | `SERVER_MAXPLAYERS` |
| World Size | 3500 | `SERVER_WORLDSIZE` |
| Seed | 12345 | `SERVER_SEED` |
| Tickrate | 30 | `SERVER_TICKRATE` |
| Save Interval | 300s | `SERVER_SAVEINTERVAL` |

### Ports

| Port | Protocol | Purpose |
|------|----------|---------|
| 28015 | TCP/UDP | Game clients |
| 28016 | TCP | RCON console |
| 28082 | UDP | Steam Query |
| 22 | TCP | SSH (restrict!) |

### Environment Variables

```bash
export SERVER_HOSTNAME="My Rust Server [2x|PVP]"
export SERVER_MAXPLAYERS=50
export SERVER_WORLDSIZE=3500
export SERVER_SEED=12345
export RCON_PASSWORD="your-secure-password"  # REQUIRED
```

---

## Common Operations

### Server Management

```bash
# Start/stop/restart
make start
make stop
make restart

# View logs
make logs

# Check status
make status
```

### Maintenance

```bash
# Update server and Oxide
make update

# Create backup
make backup

# Map wipe (keeps blueprints)
make wipe-map

# Full wipe
make wipe-full
```

### Infrastructure

```bash
# Terraform
make tf-init
make tf-plan
make tf-apply
make tf-destroy

# hcloud CLI
make hcloud-create
make hcloud-destroy
make hcloud-ssh
```

---

## Datacenter Locations

| Code | Location | Best For |
|------|----------|----------|
| `ash` | Ashburn, VA | US East |
| `hil` | Hillsboro, OR | US West |
| `fsn1` | Falkenstein | EU Central |
| `nbg1` | Nuremberg | EU Central |
| `hel1` | Helsinki | EU/Russia |

---

## Adding Admins

Edit `server/cfg/users.cfg`:

```
ownerid 76561198012345678 "YourName" "Server owner"
moderatorid 76561198087654321 "ModName" "Moderator"
```

Then restart or run via RCON:
```
ownerid 76561198012345678 "YourName" "Server owner"
```

---

## RCON Access

Use WebRCON: https://facepunch.github.io/webrcon/

- **Host**: Your server IP
- **Port**: 28016
- **Password**: Your RCON password

---

## Troubleshooting

### Server won't start

```bash
journalctl -u rust-server -n 100
ls -la /home/rust/rust_server/RustDedicated
```

### Can't connect

```bash
# Check firewall
ss -tulnp | grep -E '28015|28016'

# Verify in Hetzner console that firewall is applied
```

### Performance issues

```bash
htop          # CPU/memory
iotop         # Disk I/O
free -h       # Memory details
```

---

## Cost Comparison

| Provider | Type | Specs | Monthly |
|----------|------|-------|---------|
| **Hetzner** | CPX41 | 8 vCPU, 16GB | **$25** |
| AWS | c5.2xlarge | 8 vCPU, 16GB | $350 |
| DigitalOcean | Premium | 8 vCPU, 16GB | $168 |

**Hetzner is 14x cheaper than AWS** for equivalent specs.

---

## Documentation

- [Hetzner Setup Guide](docs/HETZNER_SETUP.md) - Detailed deployment guide
- [Build Rules](build_rules.md) - Development standards
- [AWS Setup](docs/AWS_SETUP.md) - Legacy AWS guide

---

## License

MIT
