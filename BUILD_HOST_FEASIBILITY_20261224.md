# dew TWRP — build-host feasibility audit

Date: 2026-12-24
Author: ChatGPT
Purpose: establish a reproducible native Linux build path without changing the phone or overwriting recovery artifacts.

## Local Windows host — verified
- OS build: Windows build 22621 (reported as Windows 10 Pro by Get-ComputerInfo; build number corresponds to the Windows 11 generation, so the product-name field should be treated cautiously).
- CPU: Intel Core i5-2400, 4 cores / 4 logical processors; VT-x and SLAT reported enabled.
- RAM: 12,853,882,880 bytes (approximately 12 GiB).
- F: free space was reported earlier as approximately 85 GiB.
- WSL: no Linux distribution is registered; `wsl --status` returns the command usage screen rather than an installed WSL status.
- `repo`, `make`, `ninja`, `clang`, `clang++`, Docker and Podman are not available on PATH. Git and Python are installed.
- The remote shell runs as `DESKTOP-0C240DV\sala de estar`; the Administrators group is marked deny-only. `Get-WindowsOptionalFeature -Online` fails with elevation required. The current session therefore cannot enable WSL/VirtualMachinePlatform.

## Cloud runner feasibility
- This repository is owned by a personal GitHub user account, not an organization.
- Standard GitHub-hosted Ubuntu runners provide 4 vCPU, 16 GB RAM and 14 GB SSD according to current GitHub documentation.
- GitHub larger runners with 4 vCPU / 16 GB / 150 GB SSD are documented for organizations on Team and Enterprise Cloud plans. They are not an available assumption for this personal repository.
- The TWRP 14.1 minimal manifest's `default.xml` declares 1,357 projects; `twrp-default.xml` adds 33 projects/removes 18, and `remove-minimal.xml` removes 715 projects. This is still a substantial multi-repository Android source checkout, not a small standalone CMake project.

## Pinned upstream source candidate — not yet adopted
- Minimal manifest branch: `twrp-14.1`, commit `cb31ddec08f495d3f70631b22140642d0045ba0d`.
- Manifest overlay `twrp-default.xml` blob: `8813f135947bcd8f2dda726d4e81bc3f279c807e`.
- `remove-minimal.xml` blob: `a99ed28500530ace84a9d5da34caa7ea798fdac9`.
- TeamWin `android_bootable_recovery` branch `android-14.1`, commit `426b747737e7ce9e9e17da5b4d2ba883f296aec7`.
- This is an Android 14.1 TWRP source base. The device currently runs Android 17/API 37. No compatibility claim is made until the recovery builds and the API/ABI, KeyMint, VINTF, linker and SELinux interfaces are checked.

## Decision
A native build was NOT started: the current session cannot enable WSL because it lacks administrator elevation, and neither the local host nor the standard GitHub runner has a verified safe resource budget for a full Android source sync/build. Starting a speculative sync could consume the remaining disk without producing a recovery.

## Required environment to proceed
- Linux x86_64 host with administrator-controlled package installation and at least 150 GB free SSD space; 200 GB preferred.
- 32 GB RAM recommended for a practical TWRP build; 16 GB may work with low parallelism/swap but will be slower and more fragile.
- 8 CPU threads recommended; 4 can be used with reduced parallelism.
- Pin manifest and device-tree commits, shallow-sync where supported, then perform a clean recovery-only build (`vendorbootimage` for this device's layout) and retain complete build logs.

## Safety / integrity
- No WSL features or virtualization settings were changed.
- No source tree, existing recovery image, phone partition or user data was modified by this host feasibility audit.
- No new recovery image was compiled or flashed.
- Do not represent the structural GitHub CI audit as a TWRP build.