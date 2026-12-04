#!/usr/bin/env python3
"""Aktifkan plugin Google Services pada project Android hasil `flutter create`.

Dipakai hanya kalau `firebase/google-services.json` tersedia saat build.
"""

from pathlib import Path
import sys

ROOT = Path("android")
PLUGIN = "com.google.gms.google-services"
VERSION = "4.4.2"


def patch(path: Path, line: str) -> bool:
    if not path.exists():
        return False
    text = path.read_text(encoding="utf-8")
    if PLUGIN in text:
        return False
    if "plugins {" not in text:
        print(f"! Tidak menemukan blok plugins di {path}", file=sys.stderr)
        return False
    text = text.replace("plugins {", f"plugins {{\n    {line}", 1)
    path.write_text(text, encoding="utf-8")
    print(f"✓ {path} ditambahi plugin Google Services")
    return True


def main() -> int:
    changed = False
    settings_kts = ROOT / "settings.gradle.kts"
    settings_groovy = ROOT / "settings.gradle"
    if settings_kts.exists():
        changed |= patch(
            settings_kts, f'id("{PLUGIN}") version "{VERSION}" apply false'
        )
    elif settings_groovy.exists():
        changed |= patch(
            settings_groovy, f"id '{PLUGIN}' version '{VERSION}' apply false"
        )

    app_kts = ROOT / "app" / "build.gradle.kts"
    app_groovy = ROOT / "app" / "build.gradle"
    if app_kts.exists():
        changed |= patch(app_kts, f'id("{PLUGIN}")')
    elif app_groovy.exists():
        changed |= patch(app_groovy, f"id '{PLUGIN}'")

    if not changed:
        print("Plugin Google Services sudah aktif atau tidak perlu diubah.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
