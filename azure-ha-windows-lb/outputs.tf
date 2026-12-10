output "resource_group_name" {
  description = "Name of the created Resource Group"
  value       = azurerm_resource_group.rg.name
}

output "load_balancer_name" {
  description = "Name of the Standard Load Balancer"
  value       = azurerm_lb.lb.name
}

output "load_balancer_public_ip" {
  description = "Public IP address of the Load Balancer"
  value       = azurerm_public_ip.lb_pip.ip_address
}

output "web_app_url" {
  description = "URL to test Load Balancer traffic distribution"
  value       = "http://${azurerm_public_ip.lb_pip.ip_address}"
}

output "availability_set_name" {
  description = "Name of the Availability Set"
  value       = azurerm_availability_set.avail_set.name
}

output "vm_names" {
  description = "List of deployed Windows Virtual Machine names"
  value       = azurerm_windows_virtual_machine.web_vm[*].name
}

output "vm_private_ips" {
  description = "List of private IP addresses assigned to the VMs"
  value       = azurerm_network_interface.vm_nic[*].private_ip_address
}

output "rdp_connection_endpoints" {
  description = "RDP addresses (IP:Port) to connect to each Windows VM via Load Balancer NAT"
  value = [
    for idx, vm in azurerm_windows_virtual_machine.web_vm :
    "${vm.name} -> ${azurerm_public_ip.lb_pip.ip_address}:${50001 + idx}"
  ]
}

