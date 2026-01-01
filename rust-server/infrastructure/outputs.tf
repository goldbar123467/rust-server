# Rust Server Infrastructure Outputs - Hetzner Cloud
# All outputs consolidated here for clarity

#-------------------------------------------------------------------------------
# Primary Connection Outputs
#-------------------------------------------------------------------------------
output "server_ip" {
  description = "Server public IPv4 address"
  value       = hcloud_server.rust.ipv4_address
}

output "server_ipv6" {
  description = "Server public IPv6 address"
  value       = hcloud_server.rust.ipv6_address
}

output "server_id" {
  description = "Hetzner server ID"
  value       = hcloud_server.rust.id
}

output "server_status" {
  description = "Server status"
  value       = hcloud_server.rust.status
}

output "ssh_command" {
  description = "SSH command to connect"
  value       = "ssh root@${hcloud_server.rust.ipv4_address}"
}

output "game_connection" {
  description = "Rust client connection string"
  value       = "client.connect ${hcloud_server.rust.ipv4_address}:28015"
}

output "rcon_address" {
  description = "RCON connection address"
  value       = "${hcloud_server.rust.ipv4_address}:28016"
}

output "webrcon_url" {
  description = "WebRCON URL"
  value       = "https://facepunch.github.io/webrcon/#${hcloud_server.rust.ipv4_address}:28016"
}

#-------------------------------------------------------------------------------
# Additional Computed Outputs
#-------------------------------------------------------------------------------

output "monthly_cost_estimate" {
  description = "Estimated monthly cost (EUR)"
  value       = var.server_type == "cpx41" ? "~23 EUR (~$25 USD)" : var.server_type == "cpx51" ? "~46 EUR (~$50 USD)" : "~12 EUR (~$13 USD)"
}

output "server_specs" {
  description = "Server specifications"
  value = {
    type     = var.server_type
    vcpus    = var.server_type == "cpx41" ? 8 : var.server_type == "cpx51" ? 16 : 4
    ram_gb   = var.server_type == "cpx41" ? 16 : var.server_type == "cpx51" ? 32 : 8
    disk_gb  = var.server_type == "cpx41" ? 240 : var.server_type == "cpx51" ? 360 : 160
    location = var.location
  }
}

output "connection_info" {
  description = "All connection information"
  value = {
    ssh        = "ssh root@${hcloud_server.rust.ipv4_address}"
    game       = "client.connect ${hcloud_server.rust.ipv4_address}:28015"
    rcon       = "${hcloud_server.rust.ipv4_address}:28016"
    webrcon    = "https://facepunch.github.io/webrcon/#${hcloud_server.rust.ipv4_address}:28016"
    query_port = "${hcloud_server.rust.ipv4_address}:28082"
  }
}

output "firewall_id" {
  description = "Firewall ID"
  value       = hcloud_firewall.rust.id
}

output "ssh_key_fingerprint" {
  description = "SSH key fingerprint"
  value       = hcloud_ssh_key.rust.fingerprint
}
