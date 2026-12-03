#!/usr/bin/env bash
# Extract the left-hand toy bomb from the original transparent 1254x1254 sheet.
# The user-provided original is supplied locally, not committed to this project.
set -euo pipefail
repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
python3 - "${1:?usage: $0 SOURCE_SHEET.png [OUTPUT.webp]}" "${2:-$repo_dir/assets/power-v19/bomb.webp}" <<'PY'
from pathlib import Path
import sys
from PIL import Image

source, output = map(Path, sys.argv[1:])
with Image.open(source) as image:
    if image.size != (1254, 1254) or "A" not in image.getbands():
        raise SystemExit("Expected the original 1254 x 1254 transparent sprite sheet.")
    cut = image.convert("RGBA").crop((0, 0, 600, 1254))
# Clear only barely visible alpha=1 matte; keep true antialiasing and detached sparks.
alpha = cut.getchannel("A").point(lambda a: a if a > 1 else 0)
cut.putalpha(alpha)
bounds = alpha.getbbox()
if not bounds:
    raise SystemExit("The selected area has no artwork.")
cut = cut.crop(bounds)
cut.thumbnail((232, 232), Image.Resampling.LANCZOS)
offset = tuple((256 - a) // 2 for a in cut.size)
sprite = Image.new("RGBA", (256, 256))
sprite.paste(cut, offset)
output.parent.mkdir(parents=True, exist_ok=True)
sprite.save(output, "WEBP", lossless=True, method=6)
# Original flame base (where the luminous flame starts on the curved dark cord).
anchor_x, anchor_y = 440, 384
x = offset[0] + (anchor_x - bounds[0]) * cut.width / (bounds[2] - bounds[0])
y = offset[1] + (anchor_y - bounds[1]) * cut.height / (bounds[3] - bounds[1])
print(f"Crop bounds: {bounds}; flame base: ({x:.2f}, {y:.2f}) px; normalized: ({x/256:.5f}, {y/256:.5f})")
PY
