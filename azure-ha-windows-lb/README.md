# Azure Windows IIS Load Balancer Lab (Terraform)

This repository contains Terraform configurations to deploy a highly available Windows Server 2022 IIS web farm behind an Azure Standard Load Balancer. It is designed as a home lab setup featuring automated IIS provisioning, custom HTML host identification, inbound NAT rules for RDP access, and outbound SNAT connectivity for private VMs.

## Architecture Overview

![Architecture Diagram](images/high-level.jpg)

* **Resource Group & Networking:** Deploys an isolated Virtual Network (`10.0.0.0/16`) and subnet (`10.0.1.0/24`) protected by a Network Security Group (NSG) allowing HTTP (`80`) and RDP (`3389`) traffic.
* **High Availability:** Provisions an Availability Set (2 fault domains, 5 update domains) hosting multiple Windows Server 2022 VMs without individual public IP addresses.
* **Azure Standard Load Balancer:**
  * **HTTP Load Balancing:** Distributes incoming port `80` traffic across healthy backend VMs using an HTTP health probe.
  * **RDP Inbound NAT:** Maps unique frontend ports (`50001`, `50002`, `50003`, etc.) to port `3389` on each backend VM for direct administrative access.
  * **Outbound SNAT:** Provides outbound internet access to private VMs so Windows features and updates can be installed using the Load Balancer's public IP.
* **Automated Configuration:** Uses a PowerShell `CustomScriptExtension` to install IIS and generate a custom `iisstart.htm` landing page displaying the responding VM's hostname and private IP.

## Security Note (RDP Access)

> **Lab Demonstration Notice:** In this configuration, the `Allow-RDP-Inbound` NSG rule allows inbound traffic from `*` (`0.0.0.0/0`) solely to keep the initial deployment simple and demonstrate Load Balancer Inbound NAT port translation (`50001+` -> `3389`). 
> 
> **Production / Post-Demo Hardening:** Exposing RDP to the public internet is not recommended for long-lived environments. After verifying connectivity, remove the public Inbound NAT rules and secure RDP using one of these private-access approaches:
> * **VNet Peering (Hub-and-Spoke):** Peer this VNet with a management/hub VNet and RDP via private IPs (`10.0.1.x`) from an internal jump box.
> * **Private IP over VPN:** Connect from an on-premises/home network to the VMs' private IPs over a **Point-to-Site (P2S) / Site-to-Site (S2S) Azure VPN Gateway** (or a WireGuard/Tailscale subnet router).
> * **Azure Bastion:** Deploy Azure Bastion to connect over SSL directly from the Azure Portal with zero public ports exposed.
> * **IP Restriction:** Restrict `source_address_prefix` in the `Allow-RDP-Inbound` NSG rule to your personal public IP address (e.g., `"203.0.113.10/32"`).

## Prerequisites

* [Terraform](https://hashicorp.com) `>= 1.5.0`
* [Azure CLI](https://microsoft.com) installed and authenticated (`az login`)
* An active Azure subscription

## Project Structure

```text
.
├── images/
│   ├── high-level.jpg          # High-level architecture diagram
│   ├── terraform-outputs.png   # Terraform apply outputs
│   ├── resource-group.png      # Azure Resource Group & tags view
│   ├── load-balancer-demo.png  # Side-by-side HTTP load balancing proof
│   └── rdp-nat-demo.png        # Inbound NAT rules & active RDP session
├── main.tf                     # Core infrastructure, networking, LB, VMs, and IIS script
├── variables.tf                # Input variables and default lab values
├── outputs.tf                  # Outputs for Load Balancer IP, web URL, and RDP NAT endpoints
└── versions.tf                 # Terraform and AzureRM provider version constraints (~> 4.0)
```

## Input Variables

| Variable | Description | Type | Default |
| :--- | :--- | :--- | :--- |
| `location` | Azure region for all resources | `string` | `"eastus2"` |
| `environment` | Environment code used in naming and tags | `string` | `"PROD"` |
| `app_prefix` | Workload identifier used in naming and tags | `string` | `"WEB_SVR"` |
| `vm_count` | Number of backend Windows VMs to deploy | `number` | `3` |
| `vm_size` | Azure VM SKU size | `string` | `"Standard_F1as_v7"` |
| `admin_username` | Administrator username for the Windows VMs | `string` | `"abychen"` |
| `admin_password` | Administrator password (must meet Azure complexity rules) | `string` | *Required (Sensitive)* |

## Usage

### 1. Clone the Repository
```bash
git clone <your-repo-url>
cd <your-repo-directory>
```

### 2. Initialize Terraform
```bash
terraform init
```

### 3. Configure Variables
Create a `terraform.tfvars` file (ensure this is in your `.gitignore` so secrets aren't committed) and set your admin password:

```hcl
admin_password = "YourSecurePassword123!"
# Optional overrides:
# location    = "eastus2"
# environment = "LAB"
# vm_count    = 2
```

### 4. Review and Deploy
```bash
terraform plan
terraform apply
```

## Deployment & Verification Screenshots

### 1. Terraform Apply Outputs
Terraform cleanly outputs the Load Balancer's public IP, web URL, private VM IPs, and mapped RDP NAT endpoints (`50001`–`50003`).

![Terraform Apply Outputs](images/terraform-outputs.png)

### 2. Azure Resource Group & Tagging
All deployed resources follow the enterprise naming convention (`RG-EASTUS2-PROD-WEB_SVR-01`) and inherit consistent `env`, `managed`, and `project` tags.

![Azure Resource Group Overview](images/resource-group.png)

### 3. HTTP Load Balancing Distribution
Accessing the Load Balancer public IP across separate sessions distributes traffic between backend hosts (`WEBSVR-PROD-02` and `WEBSVR-PROD-03`), verified via the custom IIS landing page.

![HTTP Load Balancer Traffic Distribution](images/load-balancer-demo.png)

### 4. Inbound NAT Rules & RDP Connectivity
Administrators connect directly to individual VMs via their assigned Load Balancer NAT ports (`40.75.2.106:50001` -> `3389`) without assigning public IPs to the VM network interfaces.

![Inbound NAT Rules and Active RDP Session](images/rdp-nat-demo.png)

### 5. Outbound SNAT Verification
Inside an RDP session on any backend VM, run the following in PowerShell to confirm outbound internet traffic routes through the Load Balancer's public IP:

```powershell
(Invoke-WebRequest -Uri "https://ipify.org" -UseBasicParsing).Content
```

## Resource Tagging

All taggable resources are automatically tagged for home lab organization:
* `env`: Matches `var.environment`
* `managed`: `"terraform"`
* `project`: Matches `var.app_prefix`

## Cleanup

To avoid ongoing Azure charges when you are finished testing, destroy all created resources:

```bash
terraform destroy
```
