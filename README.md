# Azure Cloud Administration Labs

Personal repository of hands-on Microsoft Azure labs covering Identity and Access Management (IAM), cloud networking, Key Vault security, and automation. I created these projects to practice real administration tasks and document how I solve errors.

## Certifications
- **[Microsoft Certified: Azure Administrator Associate (AZ-104)](https://learn.microsoft.com/api/credentials/share/en-us/LUIGISICA-8403/A436F8ED41F47AFB?sharingId=521657FCA5960B54)**
- **[Microsoft Certified: Azure Fundamentals (AZ-900)](https://learn.microsoft.com/api/credentials/share/en-us/LUIGISICA-8403/259BBCB06C1B698A?sharingId=521657FCA5960B54)**
- **Studying:** Microsoft Certified: Identity and Access Administrator Associate (SC-300)

## Labs List

- **[Lab 01: Custom RBAC & Least-Privilege Governance](./lab-01-iam)** *(Completed)*  
  Created a custom role (`NetOps Restricted Operator`) on a single resource group to manage virtual networks while blocking VNet and peering deletions. Tested using Azure Portal, Azure CLI, and PowerShell.
- **[Lab 02: Hub-Spoke Network & Private Link](./lab-02-hub-spoke-privatelink)** *(Completed)*  
  Deployed a Hub-and-Spoke topology in `italynorth` with VNet Peering, a Storage Private Endpoint, and a Private DNS Zone using Terraform and Azure CLI.
- **[Lab 03: Azure Key Vault with Bicep, RBAC & Soft-Delete](./lab-03-keyvault-bicep)** *(Completed)*  
  Provisioned a Key Vault in `italynorth` using modular Bicep files (`.bicep` and `.bicepparam`), enforced Data Plane RBAC authorization, and tested Soft-Delete recovery and purge via PowerShell.

## What's Inside Each Lab
- **`README.md`**: Lab goal, configuration choices, and test results.
- **Scripts / Templates**: Clean CLI, PowerShell, or IaC files with sanitized variables.
- **`TROUBLESHOOTING.md`**: Real errors I encountered during testing and how I fixed them.
