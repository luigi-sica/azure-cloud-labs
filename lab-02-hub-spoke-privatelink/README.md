# Lab 02 — Azure Hub-Spoke Network & Private Link

Building a Hub-and-Spoke network on Azure using Terraform and Azure CLI.

## What I Built

I deployed the infrastructure in **Italy North** inside Resource Group `rg-tf-hub-spoke-lab`:

- **Hub VNet (`vnet-hub`)**: `10.10.0.0/16` with a management subnet `snet-hub-mgmt` (`10.10.0.0/24`).
- **Spoke VNet (`vnet-spoke`)**: split into two subnets, `snet-01` (app) and `snet-02` (private endpoint).
- **VNet Peering**: bidirectional peering between Hub and Spoke (`Connected` / `FullyInSync`).
- **Storage & Private Link**: an Azure Storage Account connected to a Private Endpoint (`pe-storage-blob`) and a Private DNS Zone (`privatelink.blob.core.windows.net`).

## Why I Did Not Deploy Azure Firewall

In a real production Hub-and-Spoke environment, the Hub VNet usually hosts a central firewall (like **Azure Firewall** or an **NVA**) to inspect traffic and route between multiple Spokes using User Defined Routes (UDRs).

I chose not to deploy an appliance in this lab for two reasons:

- **Cost control:** Azure Firewall and NVA virtual machines have high hourly costs. My goal here was to practice VNet Peering, Private Link, and Private DNS at low cost.
- **Lab scope and future improvements:** With only one Spoke connecting to a Storage Account over a Private Endpoint, a firewall is not required for connectivity. Still, `vnet-hub` (`10.10.0.0/16`) has enough free IP space for future resources (like an `AzureFirewallSubnet` or an NVA) without changing the network layout.

## Project Files

- `providers.tf` & `main.tf` — Terraform code for all Azure resources.
- `commands.sh` — Terraform and Azure CLI commands I used in this lab.
- `TROUBLESHOOTING.md` — Issues I ran into during deployment and how I fixed them.

## Deployment & Cleanup

All commands are saved in [`commands.sh`](./commands.sh):

```bash
terraform init
terraform validate
terraform apply -auto-approve
terraform destroy -auto-approve
```

## Verification

I used Azure CLI to verify the deployment:

- **VNet Peering:** status is `Connected` and `FullyInSync`.
- **Private Endpoint NIC:** private IP address `10.20.1.4` assigned to `pe-storage-blob`.

![Azure CLI Verification](assets/lab-02-verification.png)

## Troubleshooting

See [`TROUBLESHOOTING.md`](./TROUBLESHOOTING.md) for the issues I hit (region restrictions, Resource Group cleanup lock, and Private Endpoint IP lookup) and how I solved them.