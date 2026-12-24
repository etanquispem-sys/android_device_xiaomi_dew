#!/usr/bin/env python3
"""Fail-fast structural checks for the dew recovery device tree.

This is a source-level gate. It does not replace a native TWRP build or hardware
validation of metadata encryption, KeyMint, Gatekeeper, TEE, touch, or USB.
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REQUIRED = (
    "BoardConfig.mk",
    "device.mk",
    "AndroidProducts.mk",
    "recovery.fstab",
    "recovery/root/init.recovery.mt6768.rc",
)
LOGICAL = (
    "system", "system_ext", "vendor", "product",
    "mi_ext", "vendor_dlkm", "odm_dlkm", "system_dlkm",
)


def read(rel: str) -> str:
    path = ROOT / rel
    return path.read_text(encoding="utf-8", errors="replace") if path.is_file() else ""


def parse_fstab(text: str) -> list[tuple[str, str, str, str]]:
    entries = []
    for raw in text.splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        fields = line.split(None, 3)
        if len(fields) == 4:
            entries.append((fields[0], fields[1], fields[2], fields[3]))
    return entries


def main() -> int:
    errors: list[str] = []
    notes: list[str] = []
    print("dew device-tree structural audit")
    print(f"root: {ROOT}")

    for rel in REQUIRED:
        if (ROOT / rel).is_file():
            print(f"PASS required file: {rel}")
        else:
            errors.append(f"required file missing: {rel}")

    entries = parse_fstab(read("recovery.fstab"))
    by_mount = {mount: (fs, device, flags) for mount, fs, device, flags in entries}

    for name in LOGICAL:
        mount = "/" + name
        entry = by_mount.get(mount)
        if entry is None:
            errors.append(f"missing active logical fstab entry: {mount}")
            continue
        fs, device, flags = entry
        flagset = {item.strip().split("=", 1)[0] for item in flags.split(";")}
        if "logical" not in flagset:
            errors.append(f"{mount}: logical flag missing")
        if "slotselect" not in flagset:
            errors.append(f"{mount}: slotselect flag missing")
        if fs != "erofs":
            errors.append(f"{mount}: expected erofs, found {fs}")
        if not device or device.startswith("/dev/block/by-name/"):
            errors.append(f"{mount}: expected logical partition name, found {device!r}")
    if not any(item.startswith("missing active logical") or item.startswith("/") for item in errors):
        print(f"PASS logical fstab entries: {len(LOGICAL)}/{len(LOGICAL)}")

    data = by_mount.get("/data")
    if data is None:
        errors.append("missing active /data fstab entry")
    else:
        flags = data[2]
        if "fileencryption=" not in flags:
            errors.append("/data: fileencryption option missing")
        if "keydirectory=/metadata/vold/metadata_encryption" not in flags:
            errors.append("/data: expected metadata keydirectory missing")
        if "inlinecrypt" not in flags:
            errors.append("/data: inlinecrypt option missing")
        if all(token in flags for token in (
            "fileencryption=", "keydirectory=/metadata/vold/metadata_encryption", "inlinecrypt"
        )):
            print("PASS /data encryption fstab declarations")

    board = read("BoardConfig.mk")
    for flag in ("TW_INCLUDE_CRYPTO := true",):
        if flag not in board:
            errors.append(f"BoardConfig missing required crypto build flag: {flag}")
        else:
            print(f"PASS crypto build flag: {flag}")

    device_mk = read("device.mk")
    shipping = re.search(r"^ *PRODUCT_SHIPPING_API_LEVEL *:?= *([0-9]+)", device_mk, re.M)
    if not shipping:
        errors.append("device.mk: PRODUCT_SHIPPING_API_LEVEL missing")
    elif int(shipping.group(1)) != 35:
        errors.append(f"device.mk: expected shipping API 35 from stock ro.product.first_api_level, found {shipping.group(1)}")
    else:
        print("PASS PRODUCT_SHIPPING_API_LEVEL=35")
    patch = re.search(r"^\s*PLATFORM_SECURITY_PATCH\s*:?=\s*(\S+)", board, re.M)
    if patch and re.match(r"^2\d{3}-\d{2}-\d{2}$", patch.group(1)):
        notes.append(f"review security patch value against target firmware: {patch.group(1)}")
    version = re.search(r"^ *PLATFORM_VERSION *:?= *(\\S+)", board, re.M)
    if not version or version.group(1) != "17":
        errors.append("BoardConfig: PLATFORM_VERSION must match installed Android release 17 for KeyMint")
    else:
        print("PASS PLATFORM_VERSION=17")

    patch_level = re.search(r"^ *PLATFORM_SECURITY_PATCH *:?= *(\\S+)", board, re.M)
    if not patch_level or patch_level.group(1) != "2026-11-01":
        errors.append("BoardConfig: PLATFORM_SECURITY_PATCH must match installed ROM 2026-11-01")
    else:
        print("PASS PLATFORM_SECURITY_PATCH=2026-11-01")

    if re.search(r"^ *VENDOR_SECURITY_PATCH *:?=", board, re.M):
        errors.append("BoardConfig: do not synthesize VENDOR_SECURITY_PATCH; stock property is empty")

    init = read("recovery/root/init.recovery.mt6768.rc")
    for target in re.findall(r"^\s*import\s+(\S+)", init, re.M):
        normalized = target.lstrip("/")
        if not (ROOT / "recovery/root" / normalized).is_file() and not (ROOT / normalized).is_file():
            errors.append(f"init imports path absent from tree: {target}")

    module_dir = ROOT / "recovery/root/lib/modules/dew"
    modules = sorted(module_dir.glob("*.ko")) if module_dir.is_dir() else []
    if modules:
        print(f"INFO touch modules present: {len(modules)}; ABI/runtime load still needs device validation")
    else:
        notes.append("no dew touch .ko modules found")

    if not (ROOT / ".github/workflows").is_dir():
        errors.append("GitHub Actions workflow directory missing")
    else:
        print("PASS GitHub Actions workflow directory")

    for note in notes:
        print(f"NOTE: {note}")
    for error in errors:
        print(f"FAIL: {error}")

    print(f"RESULT: {'PASS' if not errors else 'FAIL'}; {len(errors)} error(s), {len(notes)} note(s)")
    print("SCOPE: source structure only; no TWRP build, crypto, ABI, or hardware claim.")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
