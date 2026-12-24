# TWRP dew — audit addendum: v8 image versus current source

Date: 2026-12-24
Author: ChatGPT, assisted static review of the maintainer's local workspace.
Scope: read-only inspection of the local v7/v8 vendor_boot images and comparison with the current device-tree source. No device-side write or flash was performed.

## 1. v8 does import the crypto and vibrator RC files

Both local images `vendor_boot_twrp_v7_crypto_vibrator_apex.img` and `vendor_boot_twrp_v8_no_logical.img` contain the same `init.recovery.mt6768.rc`, SHA-256:

`4170B6CE9842443FFB3BC3FE9FD4508F6F8528A02F0BB6C48797C61CEEEE2EC2`

The file imports `/init.recovery.vibrator.rc` and `/init.recovery.crypto.rc`.

The current source file in this PR does not contain those imports (blob SHA `5f71593539c9f82e7357fb1a6e9f054d99408c0f`). This is a historical divergence: v8 was produced from an earlier source state, while the current tree was reconciled later. The current tree must not be described as a byte-for-byte reproduction of the installed v8 ramdisk.

## 2. Importing the crypto RC does not make crypto operational

The RC defines `teei_daemon`, KeyMint Beanpod and Gatekeeper services, but its startup order is incomplete/circular:

- `teei_daemon` starts only after `init.svc.keystore2=running`.
- KeyMint and Gatekeeper start only after `vendor.soter.teei.init=INIT_OK` and Keystore2 is running.
- The prior v8 inventory found `system/bin/keystore2`, `system/bin/vold`, their init RC files, vold libraries and `libkeymint_support.so` absent from the recovery ramdisk.

Thus the import is real, but it does not supply the missing Keystore2/vold implementation or prove that Binder, VINTF, linker namespaces, SELinux and the TEE transport work. Do not change service order in isolation before selecting and building the exact TWRP crypto implementation.

## 3. The embedded fstab differs between images and current source

- v7 embedded `system/etc/recovery.fstab` SHA-256: `FA94238D6C1C66CCC9251112BEC665A677E5679EA565CEA2A7F8295496E66583`.
- v8 embedded `system/etc/recovery.fstab` SHA-256: `525EDE3E4056E410C676F8432BC1627ADFA21E97848F1046B049E9C4B743CC26`; v8 comments out eight logical partition entries.
- The current source `recovery.fstab` is a third version and has eight logical entries active.

Do not treat the source fstab and either image's embedded fstab as interchangeable.

## 4. Updated technical disposition

The immediate 0 MB symptom remains consistent with the recovery attempting F2FS on raw userdata while Android mounts F2FS on the metadata-encryption device-mapper mapping. The recovery still lacks a demonstrated path to create that mapping.

The correct next step is not to activate experimental RC files. Pin a TWRP/OrangeFox source base, build it natively, integrate the complete crypto runtime and dew-specific HAL/TEE dependencies, then test mapping creation before F2FS and FBE credentials.

## Actions

- Inspected local image fragments and current source.
- No scripts, fstab, RC files or binaries were modified as part of this addendum.
- No new image was built or flashed; no device partitions or user data were changed.