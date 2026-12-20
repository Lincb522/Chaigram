#!/usr/bin/env python3
"""Generate the isolated, unsigned simulator project without touching running Xcode."""
import argparse
import hashlib
import json
import os
import re
from pathlib import Path
import platform
import subprocess
import sys
from configure import SIM_CONFIG, write_config

base = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(base / "build-system/Make"))
from BuildEnvironment import get_xcode_version


def dev_configuration(source):
    # Never import the old App ID, on-disk sessions, signing or push settings.
    if not source:
        return SIM_CONFIG
    try:
        data = json.loads(Path(source).read_text())
        if not isinstance(data, dict):
            raise ValueError
        app_id = str(data.get("api_id", ""))
        digest = data.get("api_hash")
        if not (re.fullmatch("[1-9][0-9]{0,9}", app_id) and int(app_id) <= 2147483647
                and isinstance(digest, str) and re.fullmatch("[a-fA-F0-9]{32}", digest)
                and digest != "0" * 32):
            raise ValueError
    except (OSError, ValueError):
        raise SystemExit("Provide a private developer JSON with api_id and api_hash.")
    return dict(SIM_CONFIG, api_id=app_id, api_hash=digest)


# versions.json pins the Apple Silicon build. Never use its hash for an Intel executable.
INTEL_BAZEL = {"9.2.0": "14c9bcb01303b38192e0e2895051c1bcf19bf89d7e416f5aeeeb48b6b624cfbf"}


def native_bazel(spec, override):
    version, arm_hash = spec["bazel"].split(":", 1)
    arch = platform.machine()
    expected = {"arm64": arm_hash, "x86_64": INTEL_BAZEL.get(version)}.get(arch)
    if not expected:
        raise ValueError(f"No pinned Bazel {version} for {arch}.")
    # Preserve Make.py's upstream resolution on Apple Silicon.
    if override is None and arch == "arm64":
        return []
    binary = override or base / "build-input" / f"bazel-{version}-darwin-{arch}"
    if not binary.is_file() or not os.access(binary, os.X_OK):
        raise ValueError(f"Pass --bazel /path/to/bazel-{version}-darwin-{arch} or install it at {binary}")
    h = hashlib.sha256()
    with binary.open("rb") as fp:
        for chunk in iter(lambda: fp.read(1024 * 1024), b""):
            h.update(chunk)
    if h.hexdigest() != expected:
        raise ValueError(f"Bazel {version} {arch} SHA-256 mismatch. No execution.")
    print(f"Verified Bazel {version} {arch} SHA-256 {expected}")
    return ["--bazel=" + str(binary.resolve())]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true", help="Check the host, do not generate.")
    parser.add_argument("--api-source", type=Path, help="Developer JSON, outside this repo; only api_id and api_hash are read.")
    parser.add_argument("--compatible-project", action="store_true",
                        help="Allow a different Xcode for project generation only; not a build or signing override.")
    parser.add_argument("--bazel", type=Path, help="Pinned native Bazel executable. SHA-256 verified before use.")
    args = parser.parse_args()
    if args.bazel:
        args.bazel = args.bazel.resolve()
    if args.compatible_project and args.api_source:
        parser.error("Compatibility generation is for the unsigned offline configuration only.")
    if args.api_source and base in args.api_source.resolve().parents:
        parser.error("Keep the developer source outside the repository")
    selected = dev_configuration(args.api_source)
    os.chdir(base)
    spec = json.loads((base / "versions.json").read_text())
    config = base / "build-input" / ("chaigram-lab-login.json" if args.api_source else "chaigram-lab-simulator.json")
    if config.is_symlink() or config.parent.is_symlink():
        parser.error("Lab configuration must be a regular file")
    if config.exists() and json.loads(config.read_text()) != selected:
        parser.error("Unexpected configuration, refusing to replace or use it")
    print("Target:", SIM_CONFIG["bundle_id"], spec["app"], "local simulator login" if args.api_source else "simulator only; no login")
    if platform.system() != "Darwin":
        parser.error("Xcode on macOS required")
    macos = platform.mac_ver()[0]
    xcode = get_xcode_version()
    print("Selected: macOS", macos, platform.machine(), "Xcode", xcode)
    print("Upstream pins: macOS", spec["macos"], "Xcode", spec["xcode"],
          "Bazel", spec["bazel"].split(":")[0])
    if xcode != spec["xcode"] and not args.compatible_project:
        print("BLOCKED: selected Xcode does not match the project. No download or project generation started.", file=sys.stderr)
        return 3
    try:
        options = native_bazel(spec, args.bazel)
    except (ValueError, OSError) as error:
        parser.error(str(error))
    if xcode != spec["xcode"]:
        print("Compatibility: generateProject only. App build and SDK compatibility are unverified.")
        options.append("--overrideXcodeVersion")
    if args.check:
        return 0
    if not config.exists():
        config.parent.mkdir(mode=0o700, exist_ok=True)
        write_config(config, selected)
    return subprocess.call([
        sys.executable, "-B", "build-system/Make/Make.py",
        *options,
        "--cacheDir=" + str(Path.home() / "Library/Caches/ChaigramLab/Bazel"),
        "generateProject", "--configurationPath=" + str(config),
        "--xcodeManagedCodesigning", "--disableProvisioningProfiles",
        "--disableExtensions", "--noOpen"
    ])


if __name__ == "__main__":
    raise SystemExit(main())
