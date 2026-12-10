locals {
  region_upper = upper(var.location)
  env_upper    = upper(var.environment)
  app_upper    = upper(var.app_prefix)

  # Enterprise Naming Convention
  rg_name        = "RG-${local.region_upper}-${local.env_upper}-${local.app_upper}-01"
  vnet_name      = "VNET-${local.region_upper}-${local.env_upper}-${local.app_upper}-01"
  subnet_name    = "SNET-${local.region_upper}-${local.env_upper}-${local.app_upper}-01"
  nsg_name       = "NSG-${local.region_upper}-${local.env_upper}-${local.app_upper}-01"
  avail_set_name = "AS-${local.region_upper}-${local.env_upper}-${local.app_upper}_AS-01"
  pip_name       = "PIP-${local.region_upper}-${local.env_upper}-${local.app_upper}_LB-01"
  lb_name        = "LB-${local.region_upper}-${local.env_upper}-${local.app_upper}_LB-01"

  common_tags = {
    env     = var.environment
    managed = "terraform"
    project = var.app_prefix
  }

  iis_setup_script = <<-POWERSHELL
    Install-WindowsFeature -Name Web-Server -IncludeManagementTools
    $hostName = $env:COMPUTERNAME
    $privateIp = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.InterfaceAlias -notlike '*Loopback*' } | Select-Object -First 1).IPAddress
    $html = @"
    <!DOCTYPE html>
    <html>
    <head>
      <title>Azure Windows Load Balancer Demo</title>
      <style>
        body { font-family: 'Segoe UI', sans-serif; text-align: center; margin-top: 80px; background: #0f172a; color: #f8fafc; }
        .card { display: inline-block; padding: 30px 50px; border-radius: 12px; background: #1e293b; border: 1px solid #38bdf8; }
        h1 { color: #38bdf8; }
        p { font-size: 1.2rem; }
      </style>
    </head>
    <body>
      <div class="card">
        <h1>Windows Server IIS Load Balancer Active</h1>
        <p><strong>Served By Host:</strong> $hostName</p>
        <p><strong>Private IP:</strong> $privateIp</p>
      </div>
    </body>
    </html>
    "@
    Set-Content -Path 'C:\inetpub\wwwroot\iisstart.htm' -Value $html -Force
  POWERSHELL

}

# 1. Resource Group
resource "azurerm_resource_group" "rg" {
  name     = local.rg_name
  location = var.location
  tags     = local.common_tags
}

# 2. Virtual Network & Subnet
resource "azurerm_virtual_network" "vnet" {
  name                = local.vnet_name
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  tags                = local.common_tags
}

resource "azurerm_subnet" "subnet" {
  name                 = local.subnet_name
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}

# 3. Network Security Group (Allows HTTP + RDP via NAT)
resource "azurerm_network_security_group" "nsg" {
  name                = local.nsg_name
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  tags                = local.common_tags

  security_rule {
    name                       = "Allow-HTTP-Inbound"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "Allow-RDP-Inbound"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3389"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "subnet_nsg" {
  subnet_id                 = azurerm_subnet.subnet.id
  network_security_group_id = azurerm_network_security_group.nsg.id
}

# 4. Availability Set
resource "azurerm_availability_set" "avail_set" {
  name                         = local.avail_set_name
  location                     = azurerm_resource_group.rg.location
  resource_group_name          = azurerm_resource_group.rg.name
  platform_fault_domain_count  = 2
  platform_update_domain_count = 5
  managed                      = true
  tags                         = local.common_tags
}

# 5. Standard Public IP for Load Balancer
resource "azurerm_public_ip" "lb_pip" {
  name                = local.pip_name
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
  sku_tier            = "Regional"
  tags                = local.common_tags
}

# 6. Standard Load Balancer
resource "azurerm_lb" "lb" {
  name                = local.lb_name
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  sku                 = "Standard"
  sku_tier            = "Regional"
  tags                = local.common_tags

  frontend_ip_configuration {
    name                 = "Frontend-PublicIP"
    public_ip_address_id = azurerm_public_ip.lb_pip.id
  }
}

resource "azurerm_lb_backend_address_pool" "backend_pool" {
  loadbalancer_id = azurerm_lb.lb.id
  name            = "BackendPool-WebServers"
}

resource "azurerm_lb_probe" "http_probe" {
  loadbalancer_id     = azurerm_lb.lb.id
  name                = "HealthProbe-HTTP-80"
  protocol            = "Http"
  port                = 80
  request_path        = "/"
  interval_in_seconds = 5
  number_of_probes    = 2
}

resource "azurerm_lb_rule" "http_rule" {
  loadbalancer_id                = azurerm_lb.lb.id
  name                           = "LBRule-HTTP-80"
  protocol                       = "Tcp"
  frontend_port                  = 80
  backend_port                   = 80
  frontend_ip_configuration_name = "Frontend-PublicIP"
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.backend_pool.id]
  probe_id                       = azurerm_lb_probe.http_probe.id
  disable_outbound_snat          = true
}

# Outbound Rule so private VMs without Public IPs can reach the internet
resource "azurerm_lb_outbound_rule" "outbound_rule" {
  name                    = "OutboundRule-SNAT"
  loadbalancer_id         = azurerm_lb.lb.id
  protocol                = "All"
  backend_address_pool_id = azurerm_lb_backend_address_pool.backend_pool.id

  frontend_ip_configuration {
    name = "Frontend-PublicIP"
  }
}

# Inbound NAT Rules for RDP access per VM (Ports 50001, 50002, 50003...)
resource "azurerm_lb_nat_rule" "rdp_nat" {
  count                          = var.vm_count
  resource_group_name            = azurerm_resource_group.rg.name
  loadbalancer_id                = azurerm_lb.lb.id
  name                           = format("RDP-VM-%02d", count.index + 1)
  protocol                       = "Tcp"
  frontend_port                  = 50001 + count.index
  backend_port                   = 3389
  frontend_ip_configuration_name = "Frontend-PublicIP"
}

# 7. Network Interfaces (No Public IPs attached)
resource "azurerm_network_interface" "vm_nic" {
  count               = var.vm_count
  name                = format("NIC-${local.region_upper}-${local.env_upper}-${local.app_upper}-%02d", count.index + 1)
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  tags                = local.common_tags

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Dynamic"
  }
}

# Associate each NIC with Load Balancer Backend Pool
resource "azurerm_network_interface_backend_address_pool_association" "nic_lb_assoc" {
  count                   = var.vm_count
  network_interface_id    = azurerm_network_interface.vm_nic[count.index].id
  ip_configuration_name   = "internal"
  backend_address_pool_id = azurerm_lb_backend_address_pool.backend_pool.id
}

# Associate each NIC with its dedicated RDP Inbound NAT Rule
resource "azurerm_network_interface_nat_rule_association" "nic_nat_assoc" {
  count                 = var.vm_count
  network_interface_id  = azurerm_network_interface.vm_nic[count.index].id
  ip_configuration_name = "internal"
  nat_rule_id           = azurerm_lb_nat_rule.rdp_nat[count.index].id
}


resource "azurerm_windows_virtual_machine" "web_vm" {
  count               = var.vm_count
  name                = format("VM-${local.region_upper}-${local.env_upper}-${local.app_upper}-%02d", count.index + 1)
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  size                = var.vm_size
  admin_username      = var.admin_username
  admin_password      = var.admin_password
  availability_set_id = azurerm_availability_set.avail_set.id
  tags                = local.common_tags


  computer_name = substr(
    upper(replace(format("${var.app_prefix}-${var.environment}-%02d", count.index + 1), "_", "")),
    0,
    15
  )

  network_interface_ids = [
    azurerm_network_interface.vm_nic[count.index].id
  ]

  os_disk {
    name                 = format("OSDISK-${local.region_upper}-${local.env_upper}-${local.app_upper}-%02d", count.index + 1)
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2022-datacenter-azure-edition"
    version   = "latest"
  }

  depends_on = [
    azurerm_lb_outbound_rule.outbound_rule,
    azurerm_network_interface_backend_address_pool_association.nic_lb_assoc
  ]
}

resource "azurerm_virtual_machine_extension" "install_iis" {
  count                = var.vm_count
  name                 = "Install-IIS-WebServer"
  virtual_machine_id   = azurerm_windows_virtual_machine.web_vm[count.index].id
  publisher            = "Microsoft.Compute"
  type                 = "CustomScriptExtension"
  type_handler_version = "1.10"

  protected_settings = jsonencode({
    commandToExecute = "powershell.exe -ExecutionPolicy Unrestricted -NonInteractive -NoProfile -EncodedCommand ${textencodebase64(local.iis_setup_script, "UTF-16LE")}"
  })
}

