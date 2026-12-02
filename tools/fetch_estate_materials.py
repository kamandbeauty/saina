"""Fetch the pinned CC0 estate textures from Poly Haven."""
import hashlib
import json
from pathlib import Path
from urllib.request import Request, urlopen

OUT = Path(__file__).resolve().parents[1] / "assets" / "materials"
ASSETS = {
    "courtyard_stone": "cobblestone_floor_06",
    "hall_marble": "marble_01",
    "hall_wood": "wood_floor_deck",
}
MAPS = {"Diffuse": "", "Rough": "_roughness", "nor_gl": "_normal"}

def fetch(url):
    request = Request(url, headers={"User-Agent": "SainaEstateAssetBuilder/1.0"})
    with urlopen(request, timeout=25) as response:
        return response.read()

def main():
    OUT.mkdir(parents=True, exist_ok=True)
    manifest = {}
    for role, slug in ASSETS.items():
        listing = json.loads(fetch(f"https://api.polyhaven.com/files/{slug}"))
        for channel, suffix in MAPS.items():
            entry = listing[channel]["2k"]["jpg"]
            data = fetch(entry["url"])
            if hashlib.md5(data).hexdigest() != entry["md5"]:
                raise RuntimeError(f"Checksum mismatch: {slug}/{channel}")
            filename = role + suffix + ".jpg"
            (OUT / filename).write_bytes(data)
            manifest[filename] = {
                "asset": slug, "source": f"https://polyhaven.com/a/{slug}",
                "license": "CC0", "sha256": hashlib.sha256(data).hexdigest(),
            }
            print(filename, flush=True)
    (OUT / "sources.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")

if __name__ == "__main__":
    main()
