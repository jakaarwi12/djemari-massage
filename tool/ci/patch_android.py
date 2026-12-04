"""Patch build.gradle hasil `flutter create` agar memakai keystore release.

Dijalankan di GitHub Actions setelah folder android/ dibuat. Nilai password
dibaca dari environment saat Gradle build, bukan ditulis ke repo.
"""

from pathlib import Path
import sys


def patch_kotlin(path: Path) -> None:
    source = path.read_text()
    source = source.replace(
        'signingConfig = signingConfigs.getByName("debug")',
        'signingConfig = signingConfigs.getByName("release")',
    )

    if 'create("release")' not in source:
        marker = '    buildTypes {'
        signing = '''    signingConfigs {
        create("release") {
            keyAlias = System.getenv("ANDROID_KEY_ALIAS")
            keyPassword = System.getenv("ANDROID_KEY_PASSWORD")
            storeFile = file("djemari-release.jks")
            storePassword = System.getenv("ANDROID_STORE_PASSWORD")
        }
    }

    buildTypes {'''
        if marker not in source:
            sys.exit('Marker buildTypes tidak ditemukan di build.gradle.kts')
        source = source.replace(marker, signing, 1)

    path.write_text(source)


def patch_groovy(path: Path) -> None:
    source = path.read_text()
    source = source.replace(
        'signingConfig signingConfigs.debug',
        'signingConfig signingConfigs.release',
    )

    if 'signingConfigs {' not in source:
        marker = '    buildTypes {'
        signing = '''    signingConfigs {
        release {
            keyAlias System.getenv("ANDROID_KEY_ALIAS")
            keyPassword System.getenv("ANDROID_KEY_PASSWORD")
            storeFile file("djemari-release.jks")
            storePassword System.getenv("ANDROID_STORE_PASSWORD")
        }
    }

    buildTypes {'''
        if marker not in source:
            sys.exit('Marker buildTypes tidak ditemukan di build.gradle')
        source = source.replace(marker, signing, 1)

    path.write_text(source)


kotlin_file = Path('android/app/build.gradle.kts')
if kotlin_file.exists():
    patch_kotlin(kotlin_file)
else:
    patch_groovy(Path('android/app/build.gradle'))

print('Konfigurasi tanda tangan release siap.')
