variable "location" {
  description = "Azure region for all resources"
  type        = string
  default     = "eastus2"
}

variable "environment" {
  description = "Environment code used in naming (e.g., PROD, DEV)"
  type        = string
  default     = "PROD"
}

variable "app_prefix" {
  description = "Workload identifier used in naming"
  type        = string
  default     = "WEB_SVR"
}

variable "vm_count" {
  description = "Number of backend Windows VMs to deploy in the Availability Set"
  type        = number
  default     = 3
}

variable "vm_size" {
  description = "Azure VM SKU size (Standard_B2s is recommended for Windows Server)"
  type        = string
  default     = "Standard_F1as_v7"
}

variable "admin_username" {
  description = "Admin username for the Windows VMs"
  type        = string
  default     = "abychen"
}

variable "admin_password" {
  description = "Admin password for the Windows VMs (must meet Azure complexity rules)"
  type        = string
  sensitive   = true
}
