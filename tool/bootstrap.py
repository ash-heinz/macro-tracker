"""Materialize stock mobile runners without overwriting app source or local signing."""
from pathlib import Path
import shutil
import subprocess
import tempfile

from build_catalog import build

build()
root = Path(__file__).resolve().parents[1]
platforms = [p for p in ("android", "ios") if not (root / p).exists()]
if platforms:
    with tempfile.TemporaryDirectory() as tmp:
        project = Path(tmp) / "macro_tracker"
        flutter = shutil.which("flutter")
        if not flutter:
            raise SystemExit("Install Flutter 3.38.5 and add flutter to PATH.")
        subprocess.run([flutter, "create", "--no-pub", "--platforms", ",".join(platforms),
                        "--org", "app.macrotracker", str(project)], check=True)
        for platform in platforms:
            shutil.copytree(project / platform, root / platform)

manifest = root / "android/app/src/main/AndroidManifest.xml"
xml = manifest.read_text(encoding="utf-8")
if "android.permission.INTERNET" not in xml:
    xml = xml.replace("<application", '<uses-permission android:name="android.permission.INTERNET" />\n    <application', 1)
if "android:allowBackup" not in xml:
    xml = xml.replace("<application", '<application android:allowBackup="false"', 1)
manifest.write_text(xml.replace('android:label="macro_tracker"', 'android:label="Macro Tracker"'), encoding="utf-8")

# Keep the Android scanner model out of the APK. A manual number entry is always available.
properties = root / "android/gradle.properties"
setting = "dev.steenbakker.mobile_scanner.useUnbundled=true"
if setting not in properties.read_text(encoding="utf-8"):
    with properties.open("a", encoding="utf-8") as output:
        output.write("\n" + setting + "\n")

import plistlib
info = root / "ios/Runner/Info.plist"
with info.open("rb") as input_file:
    plist = plistlib.load(input_file)
plist["NSCameraUsageDescription"] = "Scan a food package barcode to look up its nutrition label."
with info.open("wb") as output:
    plistlib.dump(plist, output, sort_keys=False)
