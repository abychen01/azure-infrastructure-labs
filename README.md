# Azure Infrastructure Labs

Hands-on Microsoft Azure infrastructure deployments, networking topologies, identity management, and automation scripts using Azure CLI, PowerShell, and Infrastructure as Code (IaC).

This repository serves as a practical portfolio of core Azure administration and architecture implementations—covering virtual networking, identity & governance, storage solutions, compute workloads, and monitoring.

---

## Table of Contents

<!-- Add project links here -->

---

## Tools & Technologies

* **Cloud Platform:** Microsoft Azure (Entra ID, VNets, VMs, Storage, Monitor, Policy)
* **Automation & Scripting:** Azure CLI, PowerShell (`Az` module), Bash
* **Infrastructure as Code:** Bicep, ARM Templates, Terraform *(update based on what you use)*
* **Diagramming:** Draw.io / Excalidraw

---

## Getting Started

To replicate any of the deployments in this repository:

1. **Clone the repository:**
   ```bash
   git clone https://github.com<your-username>/azure-infrastructure-labs.git
   cd azure-infrastructure-labs
   ```

2. **Authenticate with Azure:**
   ```bash
   az login
   az account set --subscription "<your-subscription-id>"
   ```

3. **Navigate to a project folder** and follow the individual `README.md` instructions inside that directory to deploy and clean up resources.

> **Cost Management Note:** Always remember to run the cleanup commands or delete the resource group (`az group delete --name <rg-name> --yes --no-wait`) after completing a lab to avoid unexpected Azure charges.

---

## License

This project is licensed under the [MIT License](LICENSE).
