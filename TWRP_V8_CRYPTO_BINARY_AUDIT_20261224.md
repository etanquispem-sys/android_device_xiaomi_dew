# TWRP v8 crypto binary audit and /data integration
Date: 2026-12-24
Device: Redmi 15C 4G / dew / OS4.0.8.0.XBNMIXM / Android 17 API 37
Scope: static inspection of the existing v8 vendor_boot image, stock OTA, and TWRP source.

## 1. Why editing only recovery.fstab could not fix v8
The v8 image was parsed as a vendor_boot v4 image; its legacy LZ4 vendor ramdisk was decompressed and the CPIO contents inspected. The bundled `system/bin/recovery` is a prebuilt binary, not rebuilt from the current device tree.

The v8 recovery executable has no references to:
- `fscrypt_mount_metadata_encrypted`
- the metadata-encryption failure paths used by TWRP's vold integration
- `metadata_key_dir` processing used by `fscrypt_mount_metadata_encrypted`

The ramdisk also lacks:
- `system/bin/keystore2`
- `system/etc/init/keystore2.rc`
- the required KeyStore2 service wiring included by a crypto-enabled TWRP build

Consequently, the v8 executable does not contain the metadata-encryption mounting path required to create `/dev/block/mapper/userdata`. Adding `fileencryption`, `keydirectory` or `inlinecrypt` to an fstab cannot add missing executable code or services to an already-built recovery binary.

## 2. Failure recorded by v8
The captured recovery log shows:
- `/data` is treated as raw `/dev/block/mmcblk0p59`.
- The selected filesystem is F2FS.
- Mount returns `Invalid argument`.
- The userdata dm-default-key mapper is not created.
- The partition state does not acquire TWRP's `Is_Encrypted` flag before the mount attempt.

This is consistent with a pre-mount metadata-encryption failure, not proof of filesystem corruption. No filesystem repair, format, or write was attempted.

## 3. Correct upstream implementation path
The TeamWin `android-14.1` source contains the metadata-encryption flow:
- TWRP `PartitionManager::Decrypt_Data()` calls `android::vold::fscrypt_mount_metadata_encrypted()`.
- TeamWin `android_system_vold/MetadataCrypt.cpp` reads the metadata key through KeyStore2 and creates the `dm-default-key` mapping.
- The same source tree includes the KeyMint support and Keystore2 build integration selected by `TW_INCLUDE_CRYPTO := true`.

This is the required class of implementation. It remains a candidate source base only: Android 17/API 37 vendor ABI and runtime compatibility still need a native build and device test.

## 4. Firmware-specific requirements
The matching OTA establishes:
- Android 17 / API 37; `ro.product.first_api_level=35`.
- KeyMint AIDL version 3.
- Gatekeeper AIDL.
- Microtrust `teei_daemon`.
- Stock metadata-encryption key directory `/metadata/vold/metadata_encryption`.
- FBE v2, `inlinecrypt`, AES-256-XTS metadata encryption.
- No `wrappedkey` or `wrappedkey_v0` flag in the stock userdata fstab line.

Do not invent a wrapped-key option. The stock fstab parameters should be preserved exactly. KeyMint/TEE anti-rollback properties are also aligned to the running Android 17 build; do not use placeholder release or future security-patch values.

## 5. Local-only vendor package prepared
A reproducible PowerShell extractor now stages the stock runtime in the local build tree at `vendor/xiaomi/dew`. The package is not committed to the public device-tree repository.

Verified local staging result:
- 56 files, 19,621,645 bytes.
- Three executables: Microtrust TEE daemon, KeyMint AIDL v3, Gatekeeper AIDL.
- 24 vendor ELF shared objects from the direct dependency closure.
- Two vendor VINTF manifests.
- Three Android 17 system libraries placed in `/system/lib64/vendor_hal`: `libbinder_ndk.so`, `libvndksupport.so`, and `liblog.so`.
- All 24 non-empty `.ta` files from the matching OTA's `vendor_fs/thh/ta`.
- The existing recovery `libapexsupport.so` was SHA-256 checked against the OTA and is byte-identical; it is not duplicated.
- 56/56 staged file hashes verified against the generated SHA-256 manifest.
- ELF64 AArch64 DT_NEEDED closure for the TEE daemon, KeyMint and Gatekeeper: 36 objects, 0 unresolved direct/transitive shared-library dependencies against the extracted OTA system/vendor library directories.

The package deliberately excludes:
- Stock `microtrust.rc` post-fs/post-fs-data actions that create/chown `/data/vendor/*` and persistent RPMB directories.
- `init_thh` and Soter keybox provisioning helpers that run late and are not established as prerequisites for the first metadata-key mount.
- The zero-byte `isee_model.json`.
- Any key blobs, credential data, or RPMB contents.

The extractor refuses to overwrite an existing vendor package, validates required inputs, verifies the OTA/device-tree `libapexsupport.so` hash, and writes a SHA-256 manifest. The public PR contains the extractor, not proprietary payloads.

## 6. Source wiring added in this branch
- `twrp_dew.mk` conditionally inherits the local `vendor/xiaomi/dew/dew-vendor.mk`.
- Main recovery init imports `/init.recovery.crypto.rc`.
- The crypto RC starts `teei_daemon` from `on fs`, then starts KeyMint and Gatekeeper only after `vendor.soter.teei.init=INIT_OK`.
- The former circular dependency on `init.svc.keystore2=running` is removed.
- Executable-mode guards set 0755 on the three staged service binaries before starting them.
- Existing recovery service contexts include the KeyMint AIDL, remotely provisioned component, Keystore2 and Gatekeeper service names.

This is source/package integration only. The public device tree still does not contain the local proprietary binaries.

## 7. Validation boundary
Passed:
- Source-level CI checks for logical fstab entries, stock encryption options, TWRP crypto build switch, Android 17 platform version/security patch, shipping API level, crypto init import/order, optional vendor package hook, and extractor presence.
- Local staging manifest: 56 files, 56 matching hashes.
- Static ELF64 AArch64 DT_NEEDED closure: 36 objects, zero unresolved.

Not yet performed:
- Native TWRP compilation.
- Android init parser validation against the final ramdisk.
- Runtime linker namespace / symbol-version verification for Android 17 vendor libraries.
- Runtime SELinux/VINTF/Binder service registration in recovery.
- KeyMint request from recovery.
- Creation of the userdata `dm-default-key` mapper.
- FBE v2 credential unlock.
- Successful `/data` mount or storage display.

## 8. Data-preservation decision
The experimental source is wired on the PR branch, but no new image has been built or flashed. The phone remains on its existing Android slot. No data key material was read or copied. No wipe, format, filesystem repair, erase, repartition, RPMB write, or persistent partition write was performed.

**Do not flash v8 or claim /data decryption works.** The next valid acceptance test is a reproducible crypto-enabled build followed by recovery boot and observation of the metadata mapping before any attempt to mount or unlock the userdata filesystem.
