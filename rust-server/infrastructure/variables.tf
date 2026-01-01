# Rust Server Infrastructure Variables - Hetzner Cloud

#-------------------------------------------------------------------------------
# Hetzner Cloud Configuration
#-------------------------------------------------------------------------------
variable "hcloud_token" {
  description = "Hetzner Cloud API token"
  type        = string
  sensitive   = true
}

variable "project_name" {
  description = "Project name for resource naming and labels"
  type        = string
  default     = "rust-server"
}

variable "environment" {
  description = "Environment (production, staging, development)"
  type        = string
  default     = "production"
}

#-------------------------------------------------------------------------------
# Server Configuration
#-------------------------------------------------------------------------------
variable "server_name" {
  description = "Name of the Hetzner server"
  type        = string
  default     = "rust-01"
}

variable "server_type" {
  description = "Hetzner server type (cpx41 = 8 vCPU, 16GB RAM)"
  type        = string
  default     = "cpx41"

  validation {
    condition     = contains(["cpx31", "cpx41", "cpx51"], var.server_type)
    error_message = "Server type must be cpx31, cpx41, or cpx51."
  }
}

variable "image" {
  description = "OS image to use"
  type        = string
  default     = "ubuntu-24.04"
}

variable "location" {
  description = "Hetzner datacenter location"
  type        = string
  default     = "ash"

  validation {
    condition     = contains(["ash", "hil", "fsn1", "nbg1", "hel1"], var.location)
    error_message = "Location must be ash, hil, fsn1, nbg1, or hel1."
  }
}

#-------------------------------------------------------------------------------
# SSH Configuration
#-------------------------------------------------------------------------------
variable "ssh_key_name" {
  description = "Name for the SSH key in Hetzner"
  type        = string
  default     = "rust-server-key"
}

variable "ssh_public_key" {
  description = "SSH public key content"
  type        = string
}

#-------------------------------------------------------------------------------
# Security Configuration
#-------------------------------------------------------------------------------
variable "admin_ips" {
  description = "List of admin IP addresses for SSH and RCON access (CIDR format)"
  type        = list(string)
  default     = ["0.0.0.0/0", "::/0"]  # RESTRICT THIS IN PRODUCTION!

  validation {
    condition     = length(var.admin_ips) > 0
    error_message = "At least one admin IP must be specified."
  }
}

#-------------------------------------------------------------------------------
# Rust Server Configuration
#-------------------------------------------------------------------------------
variable "server_hostname" {
  description = "Rust server display name"
  type        = string
  default     = "Rust Server [Vanilla]"
}

variable "rcon_password" {
  description = "RCON password for remote administration"
  type        = string
  sensitive   = true
  default     = ""  # Must be set via tfvars or environment

  validation {
    condition     = var.rcon_password == "" || length(var.rcon_password) >= 8
    error_message = "RCON password must be at least 8 characters."
  }
}

variable "max_players" {
  description = "Maximum number of players"
  type        = number
  default     = 50

  validation {
    condition     = var.max_players >= 10 && var.max_players <= 500
    error_message = "Max players must be between 10 and 500."
  }
}

variable "world_size" {
  description = "World size (1000-6000)"
  type        = number
  default     = 3500

  validation {
    condition     = var.world_size >= 1000 && var.world_size <= 6000
    error_message = "World size must be between 1000 and 6000."
  }
}

variable "server_seed" {
  description = "Map generation seed"
  type        = number
  default     = 12345
}
