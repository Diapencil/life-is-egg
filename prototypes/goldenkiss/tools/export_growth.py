"""Export the original Aseprite loops. Requires Aseprite CLI and Pillow."""
import argparse
import json
from pathlib import Path
import shutil
import subprocess
import tempfile

from PIL import Image

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("source", type=Path)
parser.add_argument("--aseprite", default="aseprite")
args = parser.parse_args()
dest = Path(__file__).resolve().parents[1] / "src/assets/export"

with tempfile.TemporaryDirectory() as tmp:
    sheet = Path(tmp) / "growth.png"
    metadata = sheet.with_suffix(".json")
    subprocess.run([args.aseprite, "-b", args.source, "--sheet-type", "rows",
                    "--split-tags", "--sheet", sheet, "--data", metadata,
                    "--format", "json-array", "--list-tags"], check=True)
    data = json.loads(metadata.read_text(encoding="utf-8"))
    image = Image.open(sheet).convert("RGBA")
    atlas = {}
    covered = set()
    for row, tag in enumerate(data["meta"]["frameTags"]):
        name = tag["name"]
        if tag["direction"] != "forward" or name in atlas:
            raise ValueError(f"Unsupported or duplicate tag {name}")
        elapsed = 0
        ends = []
        for col, idx in enumerate(range(tag["from"], tag["to"] + 1)):
            frame = data["frames"][idx]
            x, y = col * 64, row * 64
            if frame["frame"] != dict(x=x, y=y, w=64, h=64) or idx in covered:
                raise ValueError(f"Unexpected frame layout at {idx}")
            covered.add(idx)
            box = image.crop((x, y, x+64, y+64)).getbbox()
            if not box or frame["duration"] <= 0:
                raise ValueError(f"Empty frame or invalid duration at {idx}")
            if col == 0:
                left, top, right, bottom = box
            elapsed += frame["duration"]
            ends.append(elapsed)
        # Keep the first pose as a fixed pivot for the entire loop.
        atlas[name] = [row, left, top, right-left, bottom-top, ends]
    if len(atlas) != 23 or len(covered) != len(data["frames"]):
        raise ValueError("Expected 23 tags covering all frames")
    shutil.copyfile(sheet, dest / sheet.name)
    (dest / metadata.name).write_text(json.dumps(atlas, indent=2) + "\n", encoding="utf-8")
    print(f"Exported {len(atlas)} tags and {len(covered)} frames")
