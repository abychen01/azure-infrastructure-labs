# ==============================================================================
# 1. RESOURCE GROUP
# ==============================================================================

resource "azurerm_resource_group" "rg" {
  name     = var.resource_group_name
  location = var.location
  tags     = var.tags
}

# ==============================================================================
# 2. HUB VIRTUAL NETWORK
# ==============================================================================

resource "azurerm_virtual_network" "vnet_hub" {
  name                = var.vnet_hub_name
  address_space       = var.vnet_hub_address_space
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  tags                = var.tags
}

resource "azurerm_subnet" "subnet_hub" {
  name                 = var.subnet_hub_name
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet_hub.name
  address_prefixes     = var.subnet_hub_address_prefixes
}

resource "azurerm_subnet" "subnet_hub_gw" {
  name                 = var.subnet_hub_gw_name
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet_hub.name
  address_prefixes     = var.subnet_hub_gw_address_prefixes
}

# ==============================================================================
# 3. SPOKE VIRTUAL NETWORK
# ==============================================================================

resource "azurerm_virtual_network" "vnet_spoke" {
  name                = var.vnet_spoke_name
  address_space       = var.vnet_spoke_address_space
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  tags                = var.tags
}

resource "azurerm_subnet" "subnet_spoke" {
  name                 = var.subnet_spoke_name
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet_spoke.name
  address_prefixes     = var.subnet_spoke_address_prefixes
}

resource "azurerm_network_security_group" "nsg_spoke" {
  name                = var.nsg_spoke_name
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  tags                = var.tags

  security_rule {
    name                       = "Allow-HTTP-From-VPN-And-VNet"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefixes    = concat(var.vpn_client_address_space, var.vnet_hub_address_space, var.vnet_spoke_address_space)
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "Allow-RDP-From-VPN-And-Hub"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3389"
    source_address_prefixes    = concat(var.vpn_client_address_space, var.vnet_hub_address_space)
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "Deny-All-Inbound"
    priority                   = 4096
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "spoke_nsg_assoc" {
  subnet_id                 = azurerm_subnet.subnet_spoke.id
  network_security_group_id = azurerm_network_security_group.nsg_spoke.id
}

# ==============================================================================
# 4. VNET PEERINGS (HUB-AND-SPOKE TRANSIT)
# ==============================================================================

resource "azurerm_virtual_network_peering" "hub_to_spoke" {
  name                         = var.vnet_peering_hub_to_spoke_name
  resource_group_name          = azurerm_resource_group.rg.name
  virtual_network_name         = azurerm_virtual_network.vnet_hub.name
  remote_virtual_network_id    = azurerm_virtual_network.vnet_spoke.id
  allow_virtual_network_access = true
  allow_forwarded_traffic      = true
  allow_gateway_transit        = true
}

resource "azurerm_virtual_network_peering" "spoke_to_hub" {
  name                         = var.vnet_peering_spoke_to_hub_name
  resource_group_name          = azurerm_resource_group.rg.name
  virtual_network_name         = azurerm_virtual_network.vnet_spoke.name
  remote_virtual_network_id    = azurerm_virtual_network.vnet_hub.id
  allow_virtual_network_access = true
  allow_forwarded_traffic      = true
  use_remote_gateways          = true

  depends_on = [azurerm_virtual_network_gateway.hub_gw]
}

# ==============================================================================
# 5. POINT-TO-SITE (P2S) VPN GATEWAY (MICROSOFT ENTRA ID AUTH)
# ==============================================================================

resource "azurerm_public_ip" "gw_pip" {
  name                = var.gw_pip_name
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

resource "azurerm_virtual_network_gateway" "hub_gw" {
  name                = var.gw_name
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  tags                = var.tags

  type       = "Vpn"
  vpn_type   = "RouteBased"
  generation = "Generation1"
  sku        = "VpnGw1AZ"

  active_active = false
  bgp_enabled   = true

  ip_configuration {
    name                          = "vnetGatewayConfig"
    public_ip_address_id          = azurerm_public_ip.gw_pip.id
    private_ip_address_allocation = "Dynamic"
    subnet_id                     = azurerm_subnet.subnet_hub_gw.id
  }

  vpn_client_configuration {
    address_space        = var.vpn_client_address_space
    vpn_client_protocols = ["OpenVPN"]
    vpn_auth_types       = ["AAD"]

    # Entra ID endpoints (trailing slashes are strictly required by Azure)
    aad_tenant   = "https://login.microsoftonline.com/${var.tenant_id}/"
    aad_audience = "c632b3df-fb67-4d84-bdcf-b95ad541b5c8" # Microsoft's official Azure VPN Client App ID
    aad_issuer   = "https://sts.windows.net/${var.tenant_id}/"
  }
}

# ==============================================================================
# 6. SPOKE WINDOWS SERVER (INTERNAL IIS HOST)
# ==============================================================================

resource "azurerm_network_interface" "vm_nic" {
  name                = "nic-iis-server-01"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  tags                = var.tags

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.subnet_spoke.id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_windows_virtual_machine" "iis_vm" {
  name                = var.vm_name
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  size                = var.vm_size
  admin_username      = var.vm_admin_username
  admin_password      = var.vm_admin_password
  tags                = var.tags

  network_interface_ids = [
    azurerm_network_interface.vm_nic.id,
  ]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = var.vm_publisher
    offer     = var.vm_offer
    sku       = var.vm_sku
    version   = var.vm_version
  }
}

resource "azurerm_virtual_machine_extension" "install_iis" {
  name                 = "install-iis"
  virtual_machine_id   = azurerm_windows_virtual_machine.iis_vm.id 
  publisher            = "Microsoft.Compute"
  type                 = "CustomScriptExtension"
  type_handler_version = "1.10"

  settings = jsonencode({
    commandToExecute = "powershell -ExecutionPolicy Unrestricted -Command \"Install-WindowsFeature -Name Web-Server -IncludeManagementTools\""
  })
}


# ==============================================================================
# 7. PRIVATE DNS ZONE 
# ==============================================================================

data "azurerm_virtual_network" "vnet_end_devices" {
  name                = "vnet-southindia-1"
  resource_group_name = "intune_resources"
}

resource "azurerm_private_dns_zone" "blackdrag" {
  name                = "blackdrag.com"
  resource_group_name = azurerm_resource_group.rg.name
}

resource "azurerm_private_dns_zone_virtual_network_link" "vnet-hub_link" {
  name                  = "vnet-hub_link"
  resource_group_name   = azurerm_resource_group.rg.name
  private_dns_zone_name = azurerm_private_dns_zone.blackdrag.name
  virtual_network_id    = azurerm_virtual_network.vnet_hub.id
  registration_enabled  = true
}

resource "azurerm_private_dns_zone_virtual_network_link" "vnet-spoke_link" {
  name                  = "vnet-spoke_link"
  resource_group_name   = azurerm_resource_group.rg.name
  private_dns_zone_name = azurerm_private_dns_zone.blackdrag.name
  virtual_network_id    = azurerm_virtual_network.vnet_spoke.id
  registration_enabled  = true
}

resource "azurerm_private_dns_zone_virtual_network_link" "vnet-end-devices_link" {
  name                  = "vnet-end-devices_link"
  resource_group_name   = azurerm_resource_group.rg.name
  private_dns_zone_name = azurerm_private_dns_zone.blackdrag.name
  virtual_network_id    = data.azurerm_virtual_network.vnet_end_devices.id
  registration_enabled  = true
}

resource "azurerm_private_dns_a_record" "internal" {
  name                = "internal"
  zone_name           = azurerm_private_dns_zone.blackdrag.name
  resource_group_name = azurerm_resource_group.rg.name
  ttl                 = 300
  records             = [azurerm_network_interface.vm_nic.private_ip_address]
}
