# Hub-and-Spoke P2S VPN with Private DNS & Intune Deployment

An end-to-end hybrid networking and endpoint automation lab built with **Terraform**, **Azure Private DNS**, and **Microsoft Intune**. This project provisions a segmented Hub-and-Spoke virtual network in Azure, establishes certificate-based Point-to-Site (P2S) OpenVPN connectivity, automates VPN client profile deployment via Intune Proactive Remediations, and enables internal FQDN resolution to a private IIS web server.

---

## Architecture Overview

```text
[Windows Endpoint]
   │  ├── 1. Intune Remediation deploys Azure VPN Client & XML Profile
   │  └── 2. Connects via P2S OpenVPN (Cert Auth | Pool: 10.3.0.0/24)
   ▼
[Azure Hub VNet]
   ├── GatewaySubnet ──► Virtual Network Gateway (VpnGw1AZ, Route-Based, BGP)
   └── VNet Peering (Allow Gateway Transit)
          │
          ▼
[Azure Spoke VNet]
   ├── Workload Subnet ──► Windows Server VM (IIS Internal Web App, Private IP only)
   └── Linked to ──► Azure Private DNS Zone (internal.contoso.local)
```

### Key Components
* **Hub-and-Spoke Networking:** Two peered VNets configured with `AllowGatewayTransit` on the hub and `UseRemoteGateways` on the spoke so remote VPN clients can reach spoke workloads without public IPs.
* **Point-to-Site (P2S) VPN Gateway:** Standard `VpnGw1AZ` route-based gateway configured with OpenVPN protocol and X.509 root/client certificate authentication.
* **Internal IIS Web Server:** A Windows Server VM deployed inside the spoke subnet with no public IP address, hosting an internal web application.
* **Azure Private DNS:** A private DNS zone linked to the virtual networks (with DNS forwarding/resolution configured for P2S clients) to resolve the internal IIS site via custom FQDN.
* **Intune Proactive Remediation:** Detection and remediation PowerShell scripts deployed via Microsoft Intune to silently install/configure the Azure VPN Client profile on managed endpoints.

---

## Repository Structure

```text
hub-spoke-p2s-vpn-intune-dns/
├── terraform/
│   ├── main.tf              # Core infrastructure (VNets, Peering, VPN Gateway, Windows VM)
│   ├── variables.tf         # Input variable declarations
│   ├── outputs.tf           # Resource IDs and private IP outputs
│   └── terraform.tfvars     # Environment-specific values (gitignored)
├── intune-remediation/
│   ├── detect-vpn-profile.ps1     # Checks if the Azure VPN profile is present
│   └── remediate-vpn-profile.ps1  # Installs/imports the Azure VPN profile XML
└── README.md
```

---

## Prerequisites

* **Azure Subscription** with permissions to create networking, compute, and DNS resources.
* **Terraform** `>= 1.6.0` and **Azure CLI** installed locally.
* **Self-Signed Root & Client Certificates** generated for P2S VPN authentication (Base64-encoded `.cer` data for `var.root_cert_data`).
* **Microsoft Intune** license (for testing automated profile deployment via Remediations) and a Windows 10/11 test endpoint with the **Azure VPN Client** installed.

---

## Deployment Guide

### 1. Provision Azure Infrastructure with Terraform
1. Navigate to the Terraform directory and initialize providers:
   ```bash
   cd terraform
   terraform init
   ```
2. Create a `terraform.tfvars` file with your environment details (resource names, CIDR ranges, VM credentials, and your Base64-encoded P2S root certificate).
3. Review and apply the configuration:
   ```bash
   terraform plan -out=tfplan
   terraform apply tfplan
   ```
   > **Note:** Provisioning the `VpnGw1AZ` Virtual Network Gateway typically takes **25–40 minutes**.

### 2. Configure IIS & Azure Private DNS
1. Connect to the spoke Windows Server VM (via Azure Bastion or temporary management access) and install the **Web Server (IIS)** role:
   ```powershell
   Install-WindowsFeature -Name Web-Server -IncludeManagementTools
   ```
2. Create an **Azure Private DNS Zone** (e.g., `corp.internal`) and add **Virtual Network Links** to both `vnet_hub` and `vnet_spoke`.
3. Add an **A Record** pointing your desired hostname (e.g., `intranet.corp.internal`) to the private IP address of `nic-iis-server-01`.
4. Ensure P2S clients can query Azure Private DNS (via an Azure DNS Private Resolver inbound endpoint in the hub VNet or custom DNS settings pushed in the VPN profile XML).

### 3. Deploy the VPN Profile via Intune Remediation
1. Download the **VPN Client Profile** package from the Azure Portal under your Virtual Network Gateway's **Point-to-site configuration** blade and extract `azurevpnconfig.xml`.
2. In the **Microsoft Intune Admin Center**, go to **Devices > Scripts and remediations > Create**.
3. Upload `detect-vpn-profile.ps1` (verifies whether the profile exists in `%LOCALAPPDATA%\Packages\Microsoft.AzureVpn_8wekyb3d8bbwe\LocalState`) and `remediate-vpn-profile.ps1` (deploys the `azurevpnconfig.xml` profile).
4. Assign the remediation package to your target Windows device group.

---

## Verification & Testing

1. **Endpoint Profile Check:** Confirm the Intune remediation reports **With issues -> Fixed** and the VPN profile appears inside the Windows Azure VPN Client.
2. **VPN Tunnel Connection:** Connect to the VPN from the endpoint and verify an IP is assigned from the `10.3.0.0/24` client address pool.
3. **DNS & Internal Web Access:** Open a browser on the endpoint and navigate to `http://corp.internal` to confirm DNS resolution over the tunnel and connectivity to the spoke IIS server.

---

## Cleanup

Because `VpnGw1AZ` and Standard Public IPs incur hourly charges, destroy the lab resources once testing is complete:

```bash
cd terraform
terraform destroy -auto-approve
```
