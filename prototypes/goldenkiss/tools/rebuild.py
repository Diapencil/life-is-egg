"""Run Godot 4.8 regression tests and optionally export for Web. Python 3.9+."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import zipfile

root = Path(__file__).resolve().parents[1]
src = root / "src"
build = root / "build"
web = build / "web"
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("godot", nargs="?", help="Path to the Godot 4.8 executable")
modes = parser.add_mutually_exclusive_group()
modes.add_argument("--test-only", action="store_true", help="Skip web export")
modes.add_argument("--debug", action="store_true", help="Export debug files without a release ZIP")
options = parser.parse_args()
godot = (
    options.godot
    or os.environ.get("GODOT")
    or shutil.which("godot4")
    or shutil.which("godot")
    or str(Path.home() / "Downloads/Godot.app/Contents/MacOS/Godot")
)
if not shutil.which(godot):
    parser.error("Specify the path to Godot 4.8 or set GODOT.")


def call(*args, expect=""):
    result = subprocess.run(
        [godot, "--headless", "--path", str(src), *args],
        cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        encoding="utf8", errors="replace",
    )
    log = result.stdout
    print(log, flush=True)
    if result.returncode or "ERROR:" in log or "FAIL " in log or expect not in log:
        raise SystemExit("Build or test failed. Check the log above.")


call("--import")
for case in ("life", "music", "idle"):
    script = root / "tests" / f"{case}_test.gd"
    call("--script", str(script), "--quit-after", "60", expect="PASS ")
if options.test_only:
    raise SystemExit(0)

web.mkdir(parents=True, exist_ok=True)
call("--export-debug" if options.debug else "--export-release", "Web")
for name in ("Godot-LICENSE.txt", "Galmuri-LICENSE.txt"):
    shutil.copy2(root / "licenses" / name, web / name)
# Match the checked-in release and never include local files in a package.
required = (
    "index.html", "index.js", "index.wasm", "index.pck", "index.png",
    "index.audio.position.worklet.js", "index.audio.worklet.js",
    "Godot-LICENSE.txt", "Galmuri-LICENSE.txt",
)
for name in required:
    if not (web / name).stat().st_size:
        raise SystemExit(f"Empty output file {name}")
if options.debug:
    print("PASS Web debug", web)
    raise SystemExit(0)

out = build / "goldenkiss-web.zip"
tmp = out.with_suffix(".zip.tmp")
with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as package:
    for name in required:
        package.write(web / name, name)
with zipfile.ZipFile(tmp) as package:
    if package.testzip():
        raise SystemExit("ZIP failed verification")
tmp.replace(out)
print("PASS Web ZIP", out)
