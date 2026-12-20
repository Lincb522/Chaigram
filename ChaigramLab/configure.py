#!/usr/bin/env python3
"""Produce a non-login, simulator-only input for the upstream build generator."""
import json
import os
from pathlib import Path
import sys

SIM_CONFIG = {
    "bundle_id": "zijiu.chaigram.lab",
    "api_id": "0",
    "api_hash": "0" * 32,
    "team_id": "SIMULATOR0",
    "is_internal_build": "true",
    "is_appstore_build": "false",
    "appstore_id": "0",
    "app_specific_url_scheme": "chaigramlab",
    "premium_iap_product_id": "",
    "enable_siri": False,
    "enable_icloud": False,
}

def write_config(destination, data=SIM_CONFIG):
    # Exclusive create: never overwrite locally configured developer credentials.
    flags = os.O_WRONLY | os.O_CREAT | os.O_EXCL
    with os.fdopen(os.open(destination, flags, 0o600), "w") as stream:
        json.dump(data, stream, indent=2)
        stream.write("\n")

def main():
    if len(sys.argv) != 1:
        raise SystemExit("Usage: python3 ChaigramLab/configure.py")
    root = Path(__file__).resolve().parents[1]
    if not (root / "build-system/Make/Make.py").is_file():
        raise SystemExit("Place configure.py in the Telegram-iOS/ChaigramLab folder.")
    build_input = root / "build-input"
    if build_input.is_symlink():
        raise SystemExit("Refusing symbolic-link build-input.")
    build_input.mkdir(mode=0o700, exist_ok=True)
    dest = build_input / "chaigram-lab-simulator.json"
    try:
        write_config(dest)
    except FileExistsError:
        raise SystemExit("Not overwriting existing file: " + str(dest))
    print("Simulator configuration (login and signing unavailable):", dest)

if __name__ == "__main__":
    main()
