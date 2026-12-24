# Microtrust / KeyMint startup-order audit
Date: 2026-12-24
Device: dew, HyperOS 4.0.8.0.XBNMIXM, Android 17 / API 37
Scope: experimental recovery init wiring only

## Finding
The previous experimental `init.recovery.crypto.rc` had a circular startup dependency:
- `teei_daemon` started only after `init.svc.keystore2=running`.
- KeyMint was started only after `vendor.soter.teei.init=INIT_OK`.
- `keystore2` requires the KeyMint service, so using keystore2 as the prerequisite for starting the TEE can prevent the KeyMint service from ever becoming available.

## Evidence collected read-only
On the running Android system:
- `ro.build.version.release=17`, SDK 37.
- `ro.build.version.incremental=OS4.0.8.0.XBNMIXM`.
- Active slot `_b`.
- `init.svc.teei_daemon=running`.
- `vendor.soter.teei.init=INIT_OK`.
- `init.svc.keystore2=running`.
- Service manager lists `android.hardware.security.keymint.IKeyMintDevice/default`,
  `android.hardware.security.keymint.IRemotelyProvisionedComponent/default`,
  and `android.hardware.gatekeeper.IGatekeeper/default`.
- `/data` is mounted from `/dev/block/dm-62`; `/metadata` and
  `/mnt/vendor/persist` are mounted.
- The stock OS4.0.8.0 OTA `microtrust.rc` starts `teei_daemon` from the
  `on fs` trigger after setting TEE/RPMB node permissions.
- Stock KeyMint service class is `early_hal`; stock Gatekeeper service class is `hal`.

## Change made
File: `recovery/root/init.recovery.crypto.rc`
- Moved TEE node permissions and `start teei_daemon` to `on fs`, matching
  the stock startup point.
- Starts KeyMint and Gatekeeper only after
  `vendor.soter.teei.init=INIT_OK`.
- Removed the active `init.svc.keystore2` prerequisite.
- Matched stock KeyMint/Gatekeeper init classes and users.
- Kept the stock `post-fs` and `post-fs-data` directory creation/chown
  actions out of recovery. No `/data/vendor/*`, `/persist/rpmb`, or
  `/vendor/persist/rpmb` mutations are added.
- The file remains experimental but is now imported by `init.recovery.mt6768.rc`
  on the PR branch. It has not been parsed or executed by an actual recovery init.

## Backup and integrity
- Original backed up before editing:
  `C:\Users\Sala de Estar\Desktop\TWRP_dew_Audit\source_backups\20261224_crypto_rc_prepatch\init.recovery.crypto.rc`
- Original SHA-256: `CDA872709466549ED4A855046FAC854C4E5586BDEE823CAA29593D3A13FE17DF`
- Updated SHA-256: `4EEC806436F87852E4EDEF7B92F4C5FAB82FEF72E991570E46CBB22459265BBF`

## Static checks
Passed:
- TEE, KeyMint and Gatekeeper service declarations exist.
- TEE starts on `on fs`.
- KeyMint/Gatekeeper start on TEE-ready property.
- No active keystore2 startup dependency remains.
- No active persistent-data or RPMB-directory mutation was introduced.
- Main recovery init imports the file in the PR branch; the structural CI audit checks that the imported file exists.

## Not yet validated
- Android init parser acceptance in the target recovery ramdisk.
- Service process startup in recovery, Binder registration, VINTF and SELinux.
- Linker namespace / runtime ABI compatibility in recovery.
- KeyMint operation from recovery.
- Creation of the metadata-encryption `dm-default-key` mapping.
- FBE v2 credential unlock or a successful `/data` mount.
- No native recovery build, image generation or flash was performed.

## Source integration update (2026-12-24)
- The PR branch now imports this RC from `init.recovery.mt6768.rc`.
- The `on fs` trigger also sets executable mode 0755 for the three staged service binaries before starting the TEE.
- `twrp_dew.mk` conditionally inherits `vendor/xiaomi/dew/dew-vendor.mk`; the proprietary package is staged locally and is not committed to the public repository.
- The public repository now includes a reproducible PowerShell extractor and a binary audit report.

## Decision
The corrected ordering removes a known dependency cycle, and the vendor package has been staged and hash-checked. This is still not evidence that the init parser accepts the final ramdisk, that the services start in recovery, or that `/data` decrypts. Do not flash until a native crypto-enabled TWRP build passes runtime validation.
