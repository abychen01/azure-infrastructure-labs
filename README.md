# Azure Infrastructure Labs

Hands-on Microsoft Azure infrastructure deployments, networking topologies, identity management, and automation scripts using Azure CLI, PowerShell, and Infrastructure as Code (IaC).

This repository serves as a practical portfolio of core Azure administration and architecture implementations—covering virtual networking, identity & governance, storage solutions, compute workloads, and security.

---

## Table of Contents

| Lab / Project | Description | Key Technologies |
| :--- | :--- | :--- |
| **[Hub-and-Spoke Private Access & Entra ID P2S VPN](./azure-vpn-private-access)** | Deploys a Hub-and-Spoke network topology with an Entra ID-authenticated Point-to-Site VPN Gateway, a Zero-Trust Spoke NSG, an internal IIS web server, and multi-VNet Private DNS resolution. | Terraform, Azure VNet Peering, VPN Gateway, Entra ID, NSG, Private DNS, Intune |
| **[High Availability Windows IIS Web Farm & Load Balancer](./azure-ha-windows-lb)** | Deploys a multi-VM Windows Server 2022 IIS web farm inside an Availability Set behind an Azure Standard Load Balancer, featuring automated PowerShell provisioning, Inbound NAT rules for RDP access, and Outbound SNAT for private VMs. | Terraform, Azure Load Balancer (NAT & SNAT), Availability Sets, Windows Server, IIS, PowerShell, NSG |

---

## Tools & Technologies

* **Cloud Platform:** Microsoft Azure (Entra ID, VNets, VPN Gateway, Private DNS, NSGs, VMs, Storage, Policy)
* **Infrastructure as Code:** Terraform
* **Automation & Endpoint Management:** Azure CLI, PowerShell, Microsoft Intune (Proactive Remediations)
* **Diagramming:** Draw.io / Excalidraw

---

## Getting Started

To replicate any of the deployments in this repository:

1. **Clone the repository:**
   ```bash
   git clone https://github.com/abychen01/azure-infrastructure-labs.git
   cd azure-infrastructure-labs
   ```

2. **Authenticate with Azure:**
   ```bash
   az login
   az account set --subscription "<your-subscription-id>"
   ```

3. **Navigate to a project folder** and follow the individual `README.md` instructions inside that directory to deploy and clean up resources.

> **Cost Management Note:** Always remember to run `terraform destroy` or delete the resource group (`az group delete --name <rg-name> --yes --no-wait`) immediately after completing a lab to avoid ongoing Azure charges.
