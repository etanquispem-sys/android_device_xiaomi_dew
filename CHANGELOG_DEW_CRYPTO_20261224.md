# Changelog ? dew recovery crypto ? 2026-12-24

## Change: preserve recovery-specific /data and /metadata fstab entries

- Author: ChatGPT (assisted source maintenance)
- Branch: crypto/dew-pbrp-metadata-20261224
- Base/head before this change: 9af51a948c554ce31f84654cd4d560fa9a13e4a5
- Files changed:
  - BoardConfig.mk
  - tools/audit_device_tree.py
  - DEW_METADATA_ENCRYPTION_INTEGRATION_20261224.md
  - RECOVERY_STATUS.md
  - CHANGELOG_DEW_CRYPTO_20261224.md (new)
- Previous state: TeamWin's additional vendor-fstab pass was not disabled. TeamWin partitionmanager.cpp can reparse vendor fstab and replace the earlier /data and /metadata entries. dew's stock vendor fstab does not explicitly declare metadata_encryption=.
- Change: set TW_SKIP_ADDITIONAL_FSTAB := true so the device tree's recovery fstab remains authoritative. Add source audit assertions for this setting and exactly one /data and /metadata entry. Document the parser behavior and validation boundary.
- Reason: preserve the recovery-specific metadata_encryption=aes-256-xts setting instead of allowing the stock vendor fstab to silently override it.
- Risk: if the device tree omitted another partition needed from vendor's additional fstab, that entry would no longer be auto-imported. Current recovery fstab explicitly declares the eight known logical partitions plus relevant dew partitions; confirm full mount behavior in a native build before use.
- Backup: C:/Users/Sala de Estar/Desktop/TWRP_dew_Audit/source_backups/20261224_pre_skip_vendor_fstab (pre-edit file copies with matching SHA-256).
- Verification: structural audit PASS (0 errors), Python py_compile PASS, git diff --check PASS, and pre-edit backups verified by SHA-256. No native build or device runtime test claimed.
- Device impact: none. No flash, reboot, wipe, format, partition write, key read/export, RPMB access or provisioning performed.


## Entry: SELinux evidence map and stale-state reconciliation

- **Author:** ChatGPT (assisted source maintenance).
- **Branch:** `crypto/dew-pbrp-metadata-20261224`.
- **Files:** added `DEW_RECOVERY_SELINUX_EVIDENCE_MAP_20261224.md`; updated `README.md`, `RECOVERY_STATUS.md`, and this changelog.
- **Before:** SELinux blocker was described at a high level; the branch status also contained a stale statement that the crypto RC was imported. README incorrectly said logical fstab entries were commented, although the current source branch declares them active.
- **Change:** documented the exact stock vendor policy version (202404), Soter property label, executable labels, TEE/RPMB device labels, relevant domains and access distinctions; explained why stock versioned init transitions cannot be assumed in recovery. Corrected the RC state and distinguished the installed v8 image from the current source fstab.
- **Reason:** avoid policy guesswork and eliminate contradictions between the active image, source tree and branch status.
- **Backup:** `C:/Users/Sala de Estar/Desktop/TWRP_dew_Audit/source_backups/20261224_pre_selinux_evidence_map/`; four source files copied and SHA-256 verified before edits.
- **Validation boundary:** source/documentation change only. No `.te` rules, CIL import, init activation, native build, recovery boot or device write. No RPMB access or key handling.
