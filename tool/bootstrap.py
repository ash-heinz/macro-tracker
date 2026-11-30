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
