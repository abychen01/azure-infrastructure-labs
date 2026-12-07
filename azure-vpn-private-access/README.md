# Azure Hub-and-Spoke Lab: Entra ID P2S VPN, Zero-Trust NSG, IIS & Private DNS (Terraform)

This repository deploys an enterprise-style **Hub-and-Spoke network architecture** in Microsoft Azure using **Terraform**. It provisions a Point-to-Site (P2S) VPN Gateway authenticated via **Microsoft Entra ID**, an internal **Windows Server 2022 IIS web server** protected by a **Network Security Group (NSG)** in a Spoke VNet, and **Azure Private DNS** resolution across multiple Virtual Networks.

---

## Architecture Overview

![Azure Hub-and-Spoke Architecture Diagram](images/architecture-diagram.jpg)

### Key Components
* **Hub VNet (`10.1.0.0/16`):** Hosts the Azure VPN Gateway (`VpnGw1AZ`) inside `GatewaySubnet` (`10.1.1.0/27`) and serves as the centralized transit hub.
* **Spoke VNet (`10.2.0.0/16`):** Hosts the isolated internal workload (`VM-IIS-PROD-01`) inside `snet-spoke` (`10.2.0.0/24`) with **no public IP address** exposed to the internet.
* **VNet Peering & Gateway Transit:** Bi-directional peering between Hub and Spoke with `allow_gateway_transit` and `use_remote_gateways` enabled so authenticated VPN clients can reach Spoke workloads privately.
* **Identity-Based P2S VPN (`10.3.0.0/24`):** Uses OpenVPN and native **Microsoft Entra ID** authentication—eliminating self-signed certificate overhead and enforcing identity verification before network access.
* **Automated VPN Client & Profile Deployment (Microsoft Intune):** Rather than manually installing the client or importing XML profiles on endpoints, the **Azure VPN Client** (Microsoft Store App ID `9NP355QT2SQB`) is deployed via Intune App Deployment and `azurevpnconfig.xml` is automatically provisioned and maintained via [Intune Proactive Remediations (Azure-VPN-Profile)](https://github.com/abychen01/Intune-Proactive-Remediations/tree/main/Azure-VPN-Profile "Intune Proactive Remediations - Azure VPN Profile").
* **Zero-Trust Spoke NSG (`NSG-SPOKE-AUSEAST-PROD-01`):** Attached at the subnet level (`snet-spoke`) with an explicit `Deny-All-Inbound` baseline (`Priority 4096`). Only traffic originating from the authenticated VPN client pool (`10.3.0.0/24`) and internal Hub/Spoke address spaces is permitted to reach **HTTP (Port 80)** and **RDP (Port 3389)**.
* **Automated IIS Provisioning:** Uses the Azure `CustomScriptExtension` to silently install the `Web-Server` role, IIS Management Tools, and a custom landing page upon VM creation.
* **Multi-VNet Private DNS (`blackdrag.com`):** Links the Private DNS Zone to the Hub VNet, Spoke VNet, and an external endpoint VNet (`vnet-southindia-1`), automatically registering VM hostnames alongside a dedicated `https://blackdrag.com` `A` record.

---

## Repository Structure

```text
├── images/
│   ├── architecture-diagram.png      # Custom Hub-and-Spoke architecture diagram
│   ├── DNS-recordsets.png            # Private DNS Zone manual & auto-registered A records
│   ├── end-to-end-verification.png   # End-to-end VPN, Private DNS & IIS verification proof
│   ├── network topology.png          # Azure Network Watcher Hub-and-Spoke topology map
│   └── NSG.png                       # Spoke NSG zero-trust inbound rules & subnet association
├── providers.tf                      # Terraform version constraints and AzureRM provider configuration
├── variables.tf                      # Input variables for networking, NSG, VPN, Entra ID, and VM sizing
├── main.tf                           # Core infrastructure: VNets, Peering, NSG, VPN Gateway, VM, IIS & DNS
└── outputs.tf                        # Outputs for Resource Group, VPN Gateway Public IP & IIS Private IP
```

---

## Prerequisites

1. **Azure Subscription** with permissions to create networking, compute, security, and DNS resources.
2. **Microsoft Entra ID Tenant** with the official **Azure VPN Client** enterprise application (`c632b3df-fb67-4d84-bdcf-b95ad541b5c8`) consented/registered.
3. **Terraform CLI** (`>= 1.6.0`) and **Azure CLI** (`az login`) installed locally.

---

## Deployment Instructions

### 1. Clone the Repository
```bash
git clone https://github.com/<your-username>/<your-repo-name>.git
cd <your-repo-name>
```

### 2. Configure Sensitive Variables
Create a `terraform.tfvars` file in the project root (ensure `*.tfvars` is listed in `.gitignore` so credentials and tenant IDs are never committed):

```hcl
tenant_id         = "<YOUR-ENTRA-TENANT-ID>"
vm_admin_username = "abychen"
vm_admin_password = "<YOUR-STRONG-VM-PASSWORD>"
```

### 3. Initialize & Deploy
```bash
terraform init
terraform plan
terraform apply
```
*(Note: Provisioning the Azure VPN Gateway typically takes 25–35 minutes.)*

---

## Verification & Results

### 1. Azure Network Watcher Topology
Deployed Hub-and-Spoke VNet peering connecting `VNET-HUB-AUSEAST-PROD-01` to `VNET-SPOKE-AUSEAST-PROD-01`, `snet-spoke`, the attached NSG, and `VM-IIS-PROD-01`:

![Azure Network Watcher Topology](images/network%20topology.png)

### 2. Zero-Trust Subnet Security (`NSG-SPOKE-AUSEAST-PROD-01`)
Inbound access to `snet-spoke` is restricted strictly to the authenticated VPN client pool (`10.3.0.0/24`) and internal VNet subnets, with all other inbound traffic explicitly denied:

![Spoke NSG Zero-Trust Inbound Rules](images/NSG.png)

### 3. Private DNS Zone Records (`blackdrag.com`)
Both the dedicated `internal` `A` record and the auto-registered `vm-iis-prod-01` record resolve privately across all linked Virtual Networks:

![Azure Private DNS Zone Records](images/DNS-recordsets.png)

### 4. End-to-End VPN, Private DNS & IIS Access
1. **Automated Endpoint Provisioning:** Deploy the Azure VPN Client app via Intune and push the downloaded `azurevpnconfig.xml` profile silently to target endpoints using the PowerShell remediation package in [Intune-Proactive-Remediations/Azure-VPN-Profile](https://github.com/abychen01/Intune-Proactive-Remediations/tree/main/Azure-VPN-Profile "Intune Proactive Remediations - Azure VPN Profile") (`Detect-AzureVpnProfile.ps1` & `Remediate-AzureVpnProfile.ps1`).
2. **Authenticate via Entra ID:** Connect using Microsoft Entra ID credentials to receive a tunnel IP from `10.3.0.0/24` (`10.3.0.2`).
3. **Verify Private DNS & Web Server:** Resolve `https://blackdrag.com` via Azure Private DNS and access the Spoke IIS landing page:

![End-to-End VPN, Private DNS, and IIS Verification](images/end-to-end-verification.png)

---

## Cost Management & Cleanup

The `VpnGw1AZ` gateway incurs hourly charges for as long as it remains provisioned. When you finish testing, destroy all lab resources to stop billing:

```bash
terraform destroy
```
