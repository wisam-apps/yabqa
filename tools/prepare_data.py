"""Turn the raw downloads in _downloads/ into the compact assets the app reads.

Run from the project root:  python tools/prepare_data.py
"""
import json
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "_downloads"
OUT = ROOT / "app" / "assets"


def load(name, enc="utf-8-sig"):
    return json.loads((SRC / name).read_text(encoding=enc))


def dump(obj, rel):
    path = OUT / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(obj, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    return path


def quran(rows, sura_key):
    # -> [[sura_name, [aya_text, ...]], ...] in sura order
    suras = {}
    for r in rows:
        n = int(r[sura_key])
        suras.setdefault(n, [r["sora_name_ar"] if "sora_name_ar" in r else r["sura_name_ar"], []])
        suras[n][1].append(r["aya_text"].replace("\xa0", " ").strip())
    return [suras[n] for n in sorted(suras)]


def hadith(name):
    d = load(name, "utf-8")
    # -> [[number, text], ...]; drop the few empty placeholders in the source
    return [[h["hadithnumber"], h["text"].strip()] for h in d["hadiths"] if h["text"].strip()]


def azkar():
    groups = {}
    for z in load("azkar_obj.json", "utf-8"):
        groups.setdefault(z["category"].strip(), []).append(
            {"t": z["zekr"].strip(), "c": int(z["count"] or 1), "d": (z["description"] or "").strip(), "r": (z["reference"] or "").strip()}
        )
    return [{"title": k, "items": v} for k, v in groups.items()]


hafs = quran(load("hafs_data_hafsData_v18.json"), "sora")
doori = quran(load("doori_data_DooriData_v09.json"), "sura_no")
bukhari = hadith("ara-bukhari.json")
muslim = hadith("ara-muslim.json")
zikr = azkar()

# self-check: the data the app depends on is really there
assert len(hafs) == 114 and len(doori) == 114, (len(hafs), len(doori))
assert sum(len(s[1]) for s in hafs) == 6236
assert len(hafs[1][1]) == 286 and hafs[0][1][0].startswith("بِسۡمِ")
assert any(n == 5971 and "صَحَابَتِي" in t for n, t in bukhari)
assert len(bukhari) > 7000 and len(muslim) > 7000
assert {"أذكار الصباح", "أذكار المساء", "أذكار النوم"} <= {g["title"] for g in zikr}

for rel, obj in {
    "quran/hafs.json": hafs,
    "quran/doori.json": doori,
    "hadith/bukhari.json": bukhari,
    "hadith/muslim.json": muslim,
    "azkar.json": zikr,
}.items():
    p = dump(obj, rel)
    print(f"{rel}: {p.stat().st_size / 1e6:.1f} MB")

fonts = OUT / "fonts"
fonts.mkdir(parents=True, exist_ok=True)
for src, dst in {
    "hafs.18.ttf": "hafs.ttf",
    "doori.9.ttf": "doori.ttf",
    "amiri_Amiri-Regular.ttf": "Amiri-Regular.ttf",
    "amiri_Amiri-Bold.ttf": "Amiri-Bold.ttf",
    "tajawal_Tajawal-Regular.ttf": "Tajawal-Regular.ttf",
    "tajawal_Tajawal-Medium.ttf": "Tajawal-Medium.ttf",
    "tajawal_Tajawal-Bold.ttf": "Tajawal-Bold.ttf",
}.items():
    shutil.copy(SRC / src, fonts / dst)
print("fonts copied; all checks passed")
