"""Cut and compress the user's background art into app/assets/img (small JPEGs for weak phones).

    python tools/make_images.py
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC, OUT = ROOT / "brand/source", ROOT / "app/assets/img"
OUT.mkdir(parents=True, exist_ok=True)

# The Kaaba and mihrab panels of triptych.webp were too small for phone screens; those scenes are drawn in code (lib/art.dart).
jobs = {"mosque": Image.open(SRC / "mosque-lake.webp").convert("RGB")}

for name, im in jobs.items():
    p = OUT / f"{name}.jpg"
    im.save(p, quality=84, optimize=True, progressive=True)
    print(p.name, im.size, p.stat().st_size // 1024, "KB")
