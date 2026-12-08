"""Render a piece of source code to a PNG for the journey log (توثيق/صور).

    python tools/code_shot.py app/lib/challenges.dart 39 58 "حساب السلسلة" out.png

Uses Microsoft Edge in headless mode, so Arabic in the code is shaped correctly.
"""
import html
import subprocess
import sys
import tempfile
from pathlib import Path

EDGE = [
    r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
    r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
]

src, start, end, title, out = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4], Path(sys.argv[5]).resolve()
lines = Path(src).read_text(encoding="utf-8").splitlines()[start - 1 : end]
assert lines, "empty range"
code = html.escape("\n".join(lines))
lang = {"dart": "dart", "py": "python", "yaml": "yaml"}.get(Path(src).suffix.lstrip("."), "plaintext")
height = 150 + 24 * len(lines)

page = f"""<!doctype html><html><head><meta charset="utf-8">
<link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0/styles/atom-one-dark.min.css">
<script src="https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0/highlight.min.js"></script>
<script src="https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0/languages/dart.min.js"></script>
<style>
body{{margin:0;background:#0E211B;padding:28px;font-family:Tajawal,Segoe UI,sans-serif}}
.win{{background:#1b2420;border:1px solid #E3B47C55;border-radius:14px;overflow:hidden}}
.bar{{display:flex;align-items:center;gap:8px;padding:12px 16px;background:#17332B;color:#E3B47C;font-size:15px}}
.dot{{width:12px;height:12px;border-radius:50%}}
pre{{margin:0;padding:16px 20px;font:15px/24px Consolas,monospace;counter-reset:l}}
code.hljs{{background:none;padding:0}}
.t{{margin-inline-start:auto;direction:rtl}}
</style></head><body><div class="win"><div class="bar">
<span class="dot" style="background:#ff5f57"></span><span class="dot" style="background:#febc2e"></span><span class="dot" style="background:#28c840"></span>
<span style="color:#AFBDB4;margin-inline-start:12px">{html.escape(Path(src).as_posix())} : {start}-{end}</span>
<span class="t">{html.escape(title)}</span></div>
<pre><code class="language-{lang}">{code}</code></pre></div>
<script>hljs.highlightAll()</script></body></html>"""

with tempfile.TemporaryDirectory() as d:
    page_path = Path(d) / "shot.html"
    page_path.write_text(page, encoding="utf-8")
    edge = next(p for p in EDGE if Path(p).exists())
    subprocess.run(
        [edge, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--window-size=1100,{height}",
         "--virtual-time-budget=4000", f"--screenshot={out}", page_path.as_uri()],
        check=True, capture_output=True,
    )
assert out.exists() and out.stat().st_size > 1000, "screenshot failed"
print(out)
