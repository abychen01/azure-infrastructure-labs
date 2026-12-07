# Output key deployment values needed for Private DNS records and VPN verification

output "resource_group_name" {
  description = "Name of the deployed Resource Group"
  value       = azurerm_resource_group.rg.name
}

output "vpn_gateway_public_ip" {
  description = "Public IP address assigned to the Hub VPN Gateway"
  value       = azurerm_public_ip.gw_pip.ip_address
}

output "iis_vm_private_ip" {
  description = "Private IP address of the Spoke IIS Server (target for Private DNS A record)"
  value       = azurerm_network_interface.vm_nic.private_ip_address
}
