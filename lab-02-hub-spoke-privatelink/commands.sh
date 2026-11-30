#!/usr/bin/env bash
# Lab 02 - Azure Hub-Spoke Network & Private Link (Terraform + Azure CLI)
# Region: Italy North | Resource Group: rg-tf-hub-spoke-lab

# 1. Terraform - Init, Validate & Deploy
terraform init
terraform validate
terraform plan
terraform apply -auto-approve

# 2. Azure CLI - Post-Deployment Verification
# Check VNet Peering status (expected: Connected / FullyInSync)
az network vnet peering list -g rg-tf-hub-spoke-lab --vnet-name vnet-hub -o table

# Check Private Endpoint NIC and Private IP (expected: 10.20.1.4)
az network nic list -g rg-tf-hub-spoke-lab --query "[].{NIC:name, PrivateIP:ipConfigurations[0].privateIPAddress}" -o tsv

# 3. Cleanup - Destroy Resources
terraform destroy -auto-approve