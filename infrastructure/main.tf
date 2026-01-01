# Rust Dedicated Server - Hetzner Cloud Infrastructure
# Terraform configuration for CPX41 (8 vCPU, 16GB RAM) Ubuntu 24.04
#
# Cost: ~$25/month
# Locations: ash (US East), hil (US West), fsn1/nbg1/hel1 (EU)

terraform {
  required_version = ">= 1.0"
  required_providers {
    hcloud = {
      source  = "hetznercloud/hcloud"
      version = "~> 1.45"
    }
  }
}

provider "hcloud" {
  token = var.hcloud_token
}

#-------------------------------------------------------------------------------
# SSH Key
#-------------------------------------------------------------------------------
resource "hcloud_ssh_key" "rust" {
  name       = var.ssh_key_name
  public_key = var.ssh_public_key
}

#-------------------------------------------------------------------------------
# Firewall
#-------------------------------------------------------------------------------
resource "hcloud_firewall" "rust" {
  name = "${var.project_name}-firewall"

  # SSH - Restricted to admin IPs
  rule {
    direction  = "in"
    protocol   = "tcp"
    port       = "22"
    source_ips = var.admin_ips
  }

  # Rust Game Port - TCP (for RCON web)
  rule {
    direction  = "in"
    protocol   = "tcp"
    port       = "28015"
    source_ips = ["0.0.0.0/0", "::/0"]
  }

  # Rust Game Port - UDP (main game traffic)
  rule {
    direction  = "in"
    protocol   = "udp"
    port       = "28015"
    source_ips = ["0.0.0.0/0", "::/0"]
  }

  # RCON Port - Restricted to admin IPs
  rule {
    direction  = "in"
    protocol   = "tcp"
    port       = "28016"
    source_ips = var.admin_ips
  }

  # Steam Query Port - UDP
  rule {
    direction  = "in"
    protocol   = "udp"
    port       = "28082"
    source_ips = ["0.0.0.0/0", "::/0"]
  }

  # Allow all outbound
  rule {
    direction       = "out"
    protocol        = "tcp"
    port            = "1-65535"
    destination_ips = ["0.0.0.0/0", "::/0"]
  }

  rule {
    direction       = "out"
    protocol        = "udp"
    port            = "1-65535"
    destination_ips = ["0.0.0.0/0", "::/0"]
  }

  rule {
    direction       = "out"
    protocol        = "icmp"
    destination_ips = ["0.0.0.0/0", "::/0"]
  }

  labels = {
    project    = var.project_name
    managed_by = "terraform"
  }
}

#-------------------------------------------------------------------------------
# Server
#-------------------------------------------------------------------------------
resource "hcloud_server" "rust" {
  name        = var.server_name
  server_type = var.server_type
  image       = var.image
  location    = var.location
  ssh_keys    = [hcloud_ssh_key.rust.id]

  # Cloud-init for initial setup
  user_data = templatefile("${path.module}/cloud-init.yaml", {
    server_hostname = var.server_hostname
    rcon_password   = var.rcon_password
    max_players     = var.max_players
    world_size      = var.world_size
    server_seed     = var.server_seed
  })

  firewall_ids = [hcloud_firewall.rust.id]

  public_net {
    ipv4_enabled = true
    ipv6_enabled = true
  }

  labels = {
    project     = var.project_name
    environment = var.environment
    managed_by  = "terraform"
  }

  lifecycle {
    ignore_changes = [user_data]
  }
}

# Outputs are defined in outputs.tf
