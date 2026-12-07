# Azure Hub-and-Spoke Lab: Entra ID P2S VPN, Zero-Trust NSG, IIS & Private DNS (Terraform)

This repository deploys an enterprise-style **Hub-and-Spoke network architecture** in Microsoft Azure using **Terraform**. It provisions a Point-to-Site (P2S) VPN Gateway authenticated via **Microsoft Entra ID**, an internal **Windows Server 2022 IIS web server** protected by a **Network Security Group (NSG)** in a Spoke VNet, and **Azure Private DNS** resolution across multiple Virtual Networks.

---

## Architecture Overview

```text
  [ Remote Endpoint / South India VNet ]
                    │
         Entra ID Auth (OpenVPN)
         Assigned Pool: 10.3.0.0/24
                    ▼
┌───────────────────────────────────────┐
│         HUB VNet (10.1.0.0/16)        │
│  ┌─────────────────────────────────┐  │
│  │  VPN Gateway (VpnGw1AZ)         │  │
│  │  GatewaySubnet (10.1.1.0/27)    │  │
│  └────────────────┬────────────────┘  │
└───────────────────┼───────────────────┘
                    │ VNet Peering (Gateway Transit)
                    ▼
┌───────────────────────────────────────┐
│        SPOKE VNet (10.2.0.0/16)       │
│  ┌─────────────────────────────────┐  │
│  │  snet-spoke (10.2.0.0/24)       │  │
│  │  └── NSG (Allow 80/3389 VPN)    │  │
│  │       └── VM-IIS-PROD-01        │  │
│  │           (https://blackdrag.com) │
│  └─────────────────────────────────┘  │
└───────────────────────────────────────┘
```

### Key Components
* **Hub VNet (`10.1.0.0/16`):** Hosts the Azure VPN Gateway (`VpnGw1AZ`) inside `GatewaySubnet` (`10.1.1.0/27`) and serves as the centralized transit hub.
* **Spoke VNet (`10.2.0.0/16`):** Hosts the isolated internal workload (`VM-IIS-PROD-01`) inside `snet-spoke` (`10.2.0.0/24`) with **no public IP address** exposed to the internet.
* **VNet Peering & Gateway Transit:** Bi-directional peering between Hub and Spoke with `allow_gateway_transit` and `use_remote_gateways` enabled so authenticated VPN clients can reach Spoke workloads privately.
* **Identity-Based P2S VPN (`10.3.0.0/24`):** Uses OpenVPN and native **Microsoft Entra ID** authentication—eliminating self-signed certificate overhead and enforcing identity verification before network access.
* **Zero-Trust Spoke NSG (`NSG-SPOKE-AUSEAST-PROD-01`):** Attached at the subnet level (`snet-spoke`) with an explicit `Deny-All-Inbound` baseline (`Priority 4096`). Only traffic originating from the authenticated VPN client pool (`10.3.0.0/24`) and internal Hub/Spoke address spaces is permitted to reach **HTTP (Port 80)** and **RDP (Port 3389)**.
* **Automated IIS Provisioning:** Uses the Azure `CustomScriptExtension` to silently install the `Web-Server` role, IIS Management Tools, and a custom landing page upon VM creation.
* **Multi-VNet Private DNS (`blackdrag.com`):** Links the Private DNS Zone to the Hub VNet, Spoke VNet, and an external endpoint VNet (`vnet-southindia-1`), automatically registering VM hostnames alongside a dedicated `https://blackdrag.com` `A` record.

---

## Repository Structure

```text
├── providers.tf   # Terraform version constraints and AzureRM provider configuration
├── variables.tf   # Input variables for networking, NSG, VPN, Entra ID, and VM sizing
├── main.tf        # Core infrastructure: VNets, Peering, NSG, VPN Gateway, VM, IIS, and Private DNS
└── outputs.tf     # Outputs for Resource Group, VPN Gateway Public IP, and IIS Private IP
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
git clone https://github.com<your-username>/<your-repo-name>.git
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

## Verification Steps

1. **Download the VPN Profile:** In the Azure Portal, navigate to `GW-HUB-AUSEAST-PROD-01` > **Point-to-site configuration** > **Download VPN client**, and import `azurevpnconfig.xml` into the Microsoft Azure VPN Client.
2. **Authenticate via Entra ID:** Connect using your Entra ID credentials. Once established, the tunnel assigns your client an IP from `10.3.0.0/24`—the exact source range whitelisted by the Spoke NSG.
3. **Verify Private DNS & Web Server:** From your VPN-connected machine inside a linked VNet, confirm private DNS resolution and open the IIS landing page:
   ```powershell
   nslookup https://blackdrag.com
   ```
   Open a browser and navigate to **`http://blackdrag.com`** (or **`http://blackdrag.com`**).

---

## Cost Management & Cleanup

The `VpnGw1AZ` gateway incurs hourly charges for as long as it remains provisioned. When you finish testing, destroy all lab resources to stop billing:

```bash
terraform destroy
```
