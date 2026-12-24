# /data decryption — evidence and integration work
Date: 2026-12-24
Device: Redmi 15C 4G (dew), model 25078RA3EL
Firmware: Android 17 / API 37, product first API 35
Active recovery tested: TWRP 3.7.1_12-0, SDK 32, slot _b

## Confirmed on the running Android system
- `ro.crypto.state=encrypted`
- `ro.crypto.type=file`
- `ro.crypto.metadata.enabled=true`
- `ro.product.first_api_level=35`
- `/metadata` is F2FS and mounted from `/dev/block/mmcblk0p12`.
- `/data` is F2FS and mounted from `/dev/block/dm-62`.
- The stock vendor fstab declares:
  - `fileencryption=aes-256-xts:aes-256-cts:v2`
  - `keydirectory=/metadata/vold/metadata_encryption`
  - `inlinecrypt`
  - metadata encryption defaults to AES-256-XTS; no wrapped-key option appears in the userdata line.
- KeyMint AIDL v3, Gatekeeper AIDL, `teei_daemon`, `keystore2`, and `vold` are running in Android.
- Stock vendor provides init service files and VINTF manifests for KeyMint and Gatekeeper.

## Recovery failure reproduced
- TWRP v8 starts and ADB works.
- The recovery attempts to mount raw `/dev/block/mmcblk0p59` as F2FS.
- F2FS returns `Invalid argument`; recovery has no `/dev/block/mapper/userdata*` mapping.
- Manual read-only mounts of the eight logical EROFS partitions and of /metadata succeed.
- Manual read-only /vendor mount exposes the stock KeyMint, Gatekeeper, TEE and vibrator files.
- Therefore the immediate /data failure is before F2FS: recovery has not created the metadata-encryption dm-default-key mapping. FBE credential decryption is a separate later step.

## Device-tree build changes
- `BoardConfig.mk` now enables `TW_INCLUDE_CRYPTO := true`. In the selected TWRP build system this enables FBE and metadata-decryption code, including `TW_INCLUDE_FBE_METADATA_DECRYPT`.
- `device.mk` now sets `PRODUCT_SHIPPING_API_LEVEL := 35`, matching the stock `ro.product.first_api_level`.
- The recovery fstab contains the verified `keydirectory`, FBE v2 and inlinecrypt declarations.
- CI validates the crypto build switch, shipping API level, logical partitions and /data encryption flags.

## Still required before a working /data mount
1. Pin and build a compatible TWRP source base. The currently installed v8 image is a repack of an older recovery and is not rebuilt from these source changes.
2. Confirm that the pinned TWRP source actually includes metadata decryption implementation and the correct dm-default-key options-format handling for shipping API 35.
3. Integrate the device's KeyMint AIDL v3, Gatekeeper, Microtrust TEE, VINTF, required libraries, init service definitions, device nodes and SELinux policy into recovery. The fact that these services run in Android does not prove they can run in recovery.
4. Ensure /metadata and /vendor mount before the recovery crypto flow; ensure KeyMint is ready before metadata mapping.
5. Build and test the metadata dm-default-key mapping without modifying the underlying userdata filesystem.
6. Only after that succeeds, test FBE v2 credential unlock separately.
7. Verify MTP, storage size, backup/restore, touch and reboot paths.

## Integrity and data-preservation policy
- No key blobs, encrypted key material, or dm table keys were read, copied, printed, or changed.
- No format, wipe, filesystem repair, repartition, erase, or persistent partition write was performed.
- The phone was returned to Android and booted successfully; /data remained mounted on dm-62.
- No new recovery image has been built or flashed.


## Critical KeyMint anti-rollback correction (2026-12-24)
Live properties read from the running ROM:
- `ro.build.version.release=17`
- `ro.build.version.security_patch=2026-11-01`
- `ro.vendor.build.version.release=15`
- `ro.vendor.build.version.security_patch=` (empty)
- `ro.product.first_api_level=35`
- `ro.board.first_api_level=30`

The previous recovery build configuration used `PLATFORM_VERSION=99.87.36` and `PLATFORM_SECURITY_PATCH=2127-12-31`. Those placeholder/future values are not acceptable for a recovery that must ask the device's KeyMint to open existing key blobs. KeyMint implementations can enforce OS version and patch-level anti-rollback; a recovery reporting a fabricated newer version may make key upgrade/decryption fail.

Corrected on the PR branch:
- `PLATFORM_VERSION := 17`
- `PLATFORM_VERSION_LAST_STABLE := $(PLATFORM_VERSION)`
- `PLATFORM_SECURITY_PATCH := 2026-11-01`
- `VENDOR_SECURITY_PATCH` intentionally left unset because the live vendor property is empty; do not fabricate it.

CI now rejects placeholder versions, mismatched platform patch levels, and a synthesized vendor patch level. This is a source-level correction only. It has not yet been proven by a native recovery build or a KeyMint request in recovery.

## Important Android 17 distinction
The live stock userdata fstab does not declare `metadata_encryption=...:wrappedkey` or `wrappedkey_v0`. Do not add either option to recovery.fstab. Android 17 changes the hardware-wrapped-key implementation for devices that actually use wrapped keys, but that path is not evidenced for this userdata configuration.


## Microtrust startup-order correction (2026-12-24)
A read-only check of the running OS4.0.8.0.XBNMIXM Android 17 system confirmed:
- `teei_daemon` is running and `vendor.soter.teei.init=INIT_OK`.
- KeyMint AIDL v3 and Gatekeeper AIDL services are registered.
- `keystore2` is running and userdata is mounted through `/dev/block/dm-62`.
- The stock OTA `microtrust.rc` starts `teei_daemon` on the `fs` trigger after setting TEE/RPMB device-node permissions. Stock KeyMint uses class `early_hal`; Gatekeeper uses class `hal`.

The former experimental recovery RC incorrectly waited for `init.svc.keystore2=running` before starting the TEE, while KeyMint itself was gated on TEE readiness. This introduced a circular dependency. The experimental `recovery/root/init.recovery.crypto.rc` now:
1. Sets permissions on the TEE/RPMB nodes and starts `teei_daemon` on `on fs`.
2. Starts KeyMint and Gatekeeper only after `vendor.soter.teei.init=INIT_OK`.
3. Uses the stock service classes/users and excludes the stock `post-fs` / `post-fs-data` directory mutations for `/data/vendor` and persistent RPMB paths.

The file is now **imported** by the main recovery init on this PR branch. `twrp_dew.mk` conditionally inherits the local proprietary vendor package. A PowerShell extractor stages 56 OTA files (three service executables, 24 vendor shared libraries, two VINTF manifests, three system compatibility libraries, and 24 `.ta` files) outside the public repository; all 56 staged hashes were verified locally. The main init sets executable mode before starting TEE. Static source checks pass, but the init parser, linker namespace, VINTF/SELinux runtime, KeyMint call, metadata mapping, FBE unlock, and `/data` mount remain untested. No native build or flash has been completed. See `TWRP_V8_CRYPTO_BINARY_AUDIT_20261224.md`.
See `RECOVERY_CRYPTO_STARTUP_AUDIT_20261224.md` for the backup hashes and exact validation boundaries.
