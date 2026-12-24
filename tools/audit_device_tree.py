#!/usr/bin/env python3
"""Read-only structural audit for the dew recovery device tree.

This intentionally does not claim to build TWRP or validate hardware/vendor ABI.
Warnings are findings requiring maintainer review; only missing core source files
or malformed repository structure fail CI.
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


def main() -> int:
    errors: list[str] = []
    warnings: list[str] = []

    print("dew device-tree structural audit")
    print(f"root: {ROOT}")

    for rel in REQUIRED:
        if not (ROOT / rel).is_file():
            errors.append(f"required file missing: {rel}")
        else:
            print(f"OK required: {rel}")

    fstab = read("recovery.fstab")
    active_logical = []
    for name in LOGICAL:
        pattern = re.compile(rf"^\s*/dev/block/mapper/{re.escape(name)}\s+", re.M)
        if pattern.search(fstab):
            active_logical.append(name)
    commented_logical = [name for name in LOGICAL
                         if re.search(rf"^\s*#.*\b{re.escape(name)}\b", fstab, re.M)]
    if active_logical:
        print("INFO active logical fstab entries: " + ", ".join(active_logical))
    else:
        warnings.append("no active logical partition entries found in recovery.fstab")
    if commented_logical:
        warnings.append("logical partitions appear commented: " + ", ".join(commented_logical))

    data_lines = [line for line in fstab.splitlines()
                  if line.strip() and not line.lstrip().startswith("#")
                  and re.search(r"\s/data(?:\s|$)", line)]
    if not data_lines:
        warnings.append("no active /data fstab entry found")
    else:
        data_entry = " ".join(data_lines)
        if "fileencryption=" not in data_entry:
            warnings.append("/data entry has no fileencryption option")
        if "keydirectory=" not in data_entry:
            warnings.append("/data entry has no keydirectory option; metadata-encryption setup needs separate verification")

    board = read("BoardConfig.mk")
    patch = re.search(r"^\s*PLATFORM_SECURITY_PATCH\s*:?=\s*(\S+)", board, re.M)
    if patch and re.match(r"^2\d{3}-\d{2}-\d{2}$", patch.group(1)):
        warnings.append(f"unusually future PLATFORM_SECURITY_PATCH value: {patch.group(1)}")
    version = re.search(r"^\s*PLATFORM_VERSION\s*:?=\s*(\S+)", board, re.M)
    if version and version.group(1).startswith("99."):
        warnings.append(f"placeholder-looking PLATFORM_VERSION: {version.group(1)}")

    init = read("recovery/root/init.recovery.mt6768.rc")
    for target in re.findall(r"^\s*import\s+(\S+)", init, re.M):
        normalized = target.lstrip("/")
        if not (ROOT / "recovery/root" / normalized).is_file() and not (ROOT / normalized).is_file():
            warnings.append(f"init imports path not present in tree: {target}")

    modules = list((ROOT / "recovery/root/lib/modules/dew").glob("*.ko")) if (ROOT / "recovery/root/lib/modules/dew").is_dir() else []
    if modules:
        print(f"INFO touch module files present: {len(modules)} (runtime compatibility NOT verified)")
    else:
        warnings.append("no dew touch .ko modules found under recovery/root/lib/modules/dew")

    if not (ROOT / ".github/workflows").is_dir():
        warnings.append("no repository-local GitHub Actions workflow directory found")

    for item in warnings:
        print(f"WARNING: {item}")
    for item in errors:
        print(f"ERROR: {item}")

    print(f"RESULT: {len(errors)} error(s), {len(warnings)} warning(s)")
    print("LIMITATION: this is static structure checking only; no TWRP build, crypto, ABI, or device test is performed.")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
