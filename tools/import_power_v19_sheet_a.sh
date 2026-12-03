#!/usr/bin/env bash
# Usage: tools/import_power_v19_sheet_a.sh /path/to/authorized-original-sheet.png
# Requires Python with Pillow. The input artwork is not copied into the repo.
set -euo pipefail
out="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)/assets/power-v19"
mkdir -p -- "$out"
python3 - "${1:?Pass the original 1254x1254 sheet PNG}" "$out" <<'PY'
from pathlib import Path
import sys
from PIL import Image

source = Image.open(sys.argv[1])
if source.size != (1254, 1254) or source.mode != "RGBA":
    raise ValueError(f"Expected original RGBA sheet 1254x1254; got {source.mode} {source.size}")
output = Path(sys.argv[2])
# Separate at fully transparent gaps (per-column), not at the geometric midpoint.
sprites = {
    "rocket-vertical": ((0, 0, 627, 586), 230),
    "rocket-horizontal": ((627, 0, 1254, 539), 230),
    "color-bomb": ((0, 586, 627, 1254), 230),
    "kite": ((627, 539, 1254, 1254), 230),
}
for name, (quadrant, longest_side) in sprites.items():
    sprite = source.crop(quadrant)
    alpha = sprite.getchannel("A").point([0, 0] + list(range(2, 256)))
    sprite.putalpha(alpha)
    sprite = sprite.crop(alpha.getbbox())
    width, height = (round(n * longest_side / max(sprite.size)) for n in sprite.size)
    sprite = sprite.resize((width, height), Image.Resampling.LANCZOS)
    card = Image.new("RGBA", (256, 256))
    card.paste(sprite, ((256 - width) // 2, (256 - height) // 2))
    card.save(output / (name + ".webp"), lossless=True, method=6, exact=True)
    print(f"{name}: {source.crop(quadrant).size}, sprite {width}x{height}, card 256x256")
PY
