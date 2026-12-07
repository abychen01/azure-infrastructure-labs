# ==============================================================================
# GENERAL & TAGGING VARIABLES
# ==============================================================================

variable "resource_group_name" {
  description = "Name of the Resource Group to create"
  type        = string
  default     = "RG-remediation-lab"
}

variable "location" {
  description = "Azure region where resources will be deployed"
  type        = string
  default     = "Australia East"
}

variable "tags" {
  description = "Standard governance tags applied across all supported resources"
  type        = map(string)
  default = {
    environment = "lab"
    project     = "remediation-testing"
    managed_by  = "terraform"
  }
}

# ==============================================================================
# HUB VNET VARIABLES
# ==============================================================================

variable "vnet_hub_name" {
  description = "Name of the Hub Virtual Network"
  type        = string
  default     = "VNET-HUB-AUSEAST-PROD-01"
}

variable "vnet_hub_address_space" {
  description = "CIDR address space for the Hub Virtual Network"
  type        = list(string)
  default     = ["10.1.0.0/16"]
}

variable "subnet_hub_name" {
  description = "Name of the general workload subnet inside the Hub VNet"
  type        = string
  default     = "snet-hub"
}

variable "subnet_hub_address_prefixes" {
  description = "CIDR prefix for the Hub workload subnet"
  type        = list(string)
  default     = ["10.1.0.0/24"]
}

variable "subnet_hub_gw_name" {
  description = "Name of the Hub Gateway Subnet (must remain GatewaySubnet)"
  type        = string
  default     = "GatewaySubnet"
}

variable "subnet_hub_gw_address_prefixes" {
  description = "CIDR prefix for the Hub Gateway Subnet"
  type        = list(string)
  default     = ["10.1.1.0/27"]
}

# ==============================================================================
# SPOKE VNET VARIABLES
# ==============================================================================

variable "vnet_spoke_name" {
  description = "Name of the Spoke Virtual Network"
  type        = string
  default     = "VNET-SPOKE-AUSEAST-PROD-01"
}

variable "vnet_spoke_address_space" {
  description = "CIDR address space for the Spoke Virtual Network"
  type        = list(string)
  default     = ["10.2.0.0/16"]
}

variable "subnet_spoke_name" {
  description = "Name of the workload subnet inside the Spoke VNet"
  type        = string
  default     = "snet-spoke"
}

variable "subnet_spoke_address_prefixes" {
  description = "CIDR prefix for the Spoke workload subnet"
  type        = list(string)
  default     = ["10.2.0.0/24"]
}

variable "nsg_spoke_name" {
  description = "Name of the Network Security Group attached to the Spoke subnet"
  type        = string
  default     = "NSG-SPOKE-AUSEAST-PROD-01"
} 

# ==============================================================================
# VNET PEERING VARIABLES
# ==============================================================================

variable "vnet_peering_hub_to_spoke_name" {
  description = "Name of the VNet Peering connection from Hub to Spoke"
  type        = string
  default     = "peer-hub-to-spoke"
}

variable "vnet_peering_spoke_to_hub_name" {
  description = "Name of the VNet Peering connection from Spoke to Hub"
  type        = string
  default     = "peer-spoke-to-hub"
}

# ==============================================================================
# VPN GATEWAY & ENTRA ID VARIABLES
# ==============================================================================

variable "gw_pip_name" {
  description = "Name of the Public IP assigned to the VPN Gateway"
  type        = string
  default     = "pip-gw-01"
}

variable "gw_name" {
  description = "Name of the Hub Virtual Network Gateway"
  type        = string
  default     = "GW-HUB-AUSEAST-PROD-01"
}

variable "vpn_client_address_space" {
  description = "IP address pool leased to remote endpoints connected via P2S VPN"
  type        = list(string)
  default     = ["10.3.0.0/24"]
}

variable "tenant_id" {
  description = "Microsoft Entra ID Tenant ID used for P2S VPN authentication"
  type        = string
  default     = "INSERT YOUR TENANT ID HERE#"
}

# ==============================================================================
# WINDOWS SERVER (IIS) VARIABLES
# ==============================================================================

variable "vm_name" {
  description = "Name of the Windows Server Virtual Machine"
  type        = string
  default     = "VM-IIS-PROD-01"
}

variable "vm_size" {
  description = "Azure VM SKU size for the IIS server"
  type        = string
  default     = "Standard_B2ls_v2"
}

variable "vm_admin_username" {
  description = "Local administrator username for the Windows VM (set in terraform.tfvars)"
  type        = string
  default     = "abychen"
}

variable "vm_admin_password" {
  description = "Local administrator password for the Windows VM (set in terraform.tfvars)"
  type        = string
  sensitive   = true
}

variable "vm_publisher" {
  description = "Marketplace publisher for the Windows Server image"
  type        = string
  default     = "MicrosoftWindowsServer"
}

variable "vm_offer" {
  description = "Marketplace offer for the Windows Server image"
  type        = string
  default     = "WindowsServer"
}

variable "vm_sku" {
  description = "OS edition SKU for the Windows Server image"
  type        = string
  default     = "2022-datacenter-azure-edition"
}

variable "vm_version" {
  description = "Image version for the Windows Server VM"
  type        = string
  default     = "latest"
}
