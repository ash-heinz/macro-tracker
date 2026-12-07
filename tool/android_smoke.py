"""Exercise real Flutter semantics, SQLite persistence and navigation on an Android emulator."""
import pathlib
import re
import subprocess
import time
import xml.etree.ElementTree as ET

PACKAGE = "app.macrotracker.macro_tracker"
output = pathlib.Path("build/device-check")
output.mkdir(parents=True, exist_ok=True)

def adb(*args):
    return subprocess.check_output(["adb", *args], timeout=22)

def launch():
    adb("shell", "input", "keyevent", "KEYCODE_WAKEUP")
    adb("shell", "wm", "dismiss-keyguard")
    print(adb("shell", "am", "start", "-W", "-n", PACKAGE + "/.MainActivity").decode(), flush=True)

def node(label, *, partial=False, editable=False, scroll=False, line=False):
    limit = time.monotonic() + 80
    swipes = 0
    while time.monotonic() < limit:
        try:
            adb("shell", "uiautomator", "dump", "/sdcard/window.xml")
            xml = adb("shell", "cat", "/sdcard/window.xml")
            (output / "last-screen.xml").write_bytes(xml)
            nodes = list(ET.fromstring(xml).iter("node"))
            # A fresh Pixel AVD occasionally overlays the app with a launcher ANR.
            # Only dismiss that exact system dialog. App errors remain failures.
            if any(n.get("package") == "android" and n.get("text") == "Pixel Launcher isn't responding" for n in nodes):
                close = next((n for n in nodes if n.get("package") == "android" and n.get("text") == "Close app"), None)
                if close is not None:
                    tap_bounds(close.get("bounds"))
                    launch()
                    continue
            for item in nodes:
                a = item.attrib
                labels = [a.get("content-desc", ""), a.get("text", "")]
                if editable and a.get("class") == "android.widget.EditText":
                    return a
                if any(label in s.splitlines() if line else label in s if partial else label == s for s in labels):
                    return a
            if scroll and swipes < 5 and any(n.get('package') == PACKAGE for n in nodes):
                width, height = map(int, re.findall(r'(\d+)x(\d+)', adb('shell', 'wm', 'size').decode())[-1])
                adb('shell', 'input', 'swipe', str(width//2), str(height*3//4), str(width//2), str(height//3), '400')
                swipes += 1
        except (subprocess.SubprocessError, ET.ParseError):
            pass
        time.sleep(.5)
    screenshot("failed")
    xml_path = output / "last-screen.xml"
    if xml_path.exists():
        print(xml_path.read_text(encoding="utf-8")[:15000], flush=True)
    print(adb("logcat", "-d", "-t", "100", "flutter:E", "AndroidRuntime:E", "*:S").decode(errors="replace"), flush=True)
    raise RuntimeError("Missing control: " + label)

def tap(label, **options):
    bounds = node(label, **options)["bounds"]
    tap_bounds(bounds)

def tap_bounds(bounds):
    x1,y1,x2,y2 = map(int,re.findall(r"-?\d+", bounds))
    adb("shell", "input", "tap", str((x1+x2)//2), str((y1+y2)//2))

def screenshot(name):
    (output / (name + ".png")).write_bytes(adb("exec-out", "screencap", "-p"))

launch()
node("Daily intake", partial=True)
screenshot("01-diary")
tap("Add to Breakfast", scroll=True)
tap("Search 8,790 foods", editable=True)
adb("shell", "input", "text", "lentils")
node("Lentils", partial=True)
adb("shell", "input", "keyevent", "4")
tap("Lentils", partial=True)
node("Add to diary")
screenshot("02-portion")
tap("Add to diary")
node("Remove Lentils", partial=True, scroll=True)
adb("shell", "am", "force-stop", PACKAGE)
launch()
node("Remove Lentils", partial=True, scroll=True)
screenshot("03-saved-diary")
tap("Next day")
tap("Add 250 mL", scroll=True)
node("250 mL", line=True, scroll=True)
adb("shell", "am", "force-stop", PACKAGE)
launch()
node("0 mL", line=True, scroll=True)
tap("Next day")
node("250 mL", line=True, scroll=True)
screenshot("04-water-after-relaunch")
tap("Progress", partial=True)
node("Weekly intake", partial=True)
screenshot("04-progress")
tap("Future plans", partial=True)
tap("Adaptive coaching", partial=True)
node("Estimate expenditure", partial=True)
screenshot("05-future-plans")
print("Passed offline search, portion logging, process restart persistence and navigation.")
