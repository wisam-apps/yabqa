"""Draw the app icon (gold "يبقى" + crescent on dark green) and write Android launcher sizes.

    python tools/make_icon.py
"""
import subprocess
import tempfile
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
FONT = (ROOT / "app/assets/fonts/Amiri-Bold.ttf").as_uri()
OUT = ROOT / "app/assets/icon.png"
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"

page = f"""<!doctype html><html><head><meta charset="utf-8"><style>
@font-face{{font-family:A;src:url('{FONT}')}}
html,body{{margin:0;width:1024px;height:1024px;overflow:hidden}}
body{{background:radial-gradient(circle at 50% 80%,#2B5045 0%,#17332B 45%,#0E211B 100%);display:flex;flex-direction:column;align-items:center;justify-content:center}}
.moon{{width:120px;height:120px;border-radius:50%;box-shadow:-28px 12px 0 0 #E3B47C;transform:translateX(24px)}}
.w{{font:700 360px/1.6 A;padding:0 40px;background:linear-gradient(180deg,#F6D9A8,#E3B47C 55%,#C99556);-webkit-background-clip:text;color:transparent;margin-top:-90px}}
</style></head><body><div class="moon"></div><div class="w">يبقى</div></body></html>"""

with tempfile.TemporaryDirectory() as d:
    p = Path(d) / "icon.html"
    p.write_text(page, encoding="utf-8")
    subprocess.run([EDGE, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--window-size=1024,1024",
                    "--allow-file-access-from-files", f"--screenshot={OUT}", p.as_uri()], check=True, capture_output=True)

img = Image.open(OUT).convert("RGB").crop((0, 0, 1024, 1024))
img.save(OUT)
res = ROOT / "app/android/app/src/main/res"
if res.exists():
    for folder, size in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
        img.resize((size, size), Image.LANCZOS).save(res / f"mipmap-{folder}" / "ic_launcher.png")
        # adaptive icon layer (108dp); the launcher masks it to a circle/squircle
        img.resize((size * 9 // 4, size * 9 // 4), Image.LANCZOS).save(res / f"mipmap-{folder}" / "ic_launcher_full.png")
    anydpi = res / "mipmap-anydpi-v26"
    anydpi.mkdir(exist_ok=True)
    (anydpi / "ic_launcher.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@mipmap/ic_launcher_full"/>\n'
        '    <foreground android:drawable="@android:color/transparent"/>\n'
        '</adaptive-icon>\n', encoding="utf-8")
    print("launcher icons written")
print(OUT)
