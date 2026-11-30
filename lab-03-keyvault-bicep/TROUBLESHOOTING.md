# Troubleshooting Log — Lab 03 (Azure Key Vault & Bicep)

### 1. Purge Protection rejected on deployment (`BadRequest`)
- **Issue:** Setting `enablePurgeProtection: false` in `main.bicep` failed deployment with `400 Bad Request` (`The property "enablePurgeProtection" cannot be set to false. Enabling the purge protection for a vault is an irreversible action.`).
- **Fix:** Removed `enablePurgeProtection` from `main.bicep`. The Key Vault API rejects an explicit `false` and leaves it disabled by default, which allows purging the vault at the end of the lab (in production, it should be set to `true` alongside Soft-Delete).

### 2. Key Vault retained after deleting the Resource Group
- **Issue:** Running `Remove-AzResourceGroup` removed the Resource Group, but the Key Vault stayed in a soft-deleted state at the subscription level for the 7-day retention window, locking the vault name.
- **Fix:** Executed `Remove-AzKeyVault -VaultName <VAULT_NAME> -InRemovedState -Location "italynorth" -Force` after Resource Group deletion completed. Purge succeeds only when the vault is soft-deleted and Purge Protection is disabled.

---

### Expected Behavior — Soft-Delete & Recovery Verification
After running `Remove-AzKeyVaultSecret`, querying with `-InRemovedState` returned `AppDbPassword` with a 7-day `ScheduledPurgeDate`. Running `Undo-AzKeyVaultSecretRemoval` restored the secret to an active state with its original version ID and value intact.