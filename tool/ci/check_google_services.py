#!/usr/bin/env python3
"""Validasi google-services.json sebelum build.

Memastikan file yang dipasang memang untuk aplikasi Djemari di project
Firebase `tutonapp`, bukan file apptuton.
"""

from pathlib import Path
import json
import sys

EXPECTED_PROJECT = "tutonapp"
EXPECTED_PACKAGE = "com.arwis.djemari_massage"
PATH = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(
    "android/app/google-services.json"
)


def main() -> int:
    if not PATH.exists():
        print(f"::error::{PATH} tidak ditemukan.", file=sys.stderr)
        return 1

    data = json.loads(PATH.read_text(encoding="utf-8"))
    project = data.get("project_info", {}).get("project_id", "")
    clients = data.get("client", [])
    packages = [
        c.get("client_info", {})
        .get("android_client_info", {})
        .get("package_name", "")
        for c in clients
    ]

    print(f"Project Firebase : {project}")
    print(f"Package terdaftar: {', '.join(p for p in packages if p)}")

    if project != EXPECTED_PROJECT:
        print(
            f"::error::Project Firebase harus '{EXPECTED_PROJECT}', "
            f"tetapi file berisi '{project}'.",
            file=sys.stderr,
        )
        return 1

    if EXPECTED_PACKAGE not in packages:
        print(
            f"::error::Package '{EXPECTED_PACKAGE}' belum terdaftar di "
            f"google-services.json. Daftarkan aplikasi Android Djemari di "
            f"Firebase Console project {EXPECTED_PROJECT} lalu unduh ulang.",
            file=sys.stderr,
        )
        return 1

    print("✓ google-services.json cocok untuk Djemari Massage.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
