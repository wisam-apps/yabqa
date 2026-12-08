"""Copy each challenge's verse or hadith word for word from the app's own data into
app/assets/motivations.json. Nothing here is typed by hand: we only point at a source.

    python tools/make_motivations.py
"""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
A = ROOT / "app/assets"
BOOK_AR = {"bukhari": "صحيح البخاري", "muslim": "صحيح مسلم"}

# id: ("q", sura, from, to)  or  ("h", book, number, start phrase, end phrase or None = end of the quote)
SPEC = {
    "fajr": ("h", "bukhari", 574, "من صلى البردين", None),
    "five": ("q", 2, 238, 238),
    "rawatib": ("h", "muslim", 1694, "من صلى اثنتي عشرة", None),
    "duha": ("h", "muslim", 1671, "يصبح على كل سلامى", None),
    "qiyam": ("q", 32, 16, 16),
    "sujood": ("h", "muslim", 1083, "أقرب ما يكون العبد", None),
    "tasbeeh": ("h", "muslim", 1352, "من سبح الله", None),
    "wird": ("q", 35, 29, 29),
    "kahf": ("h", "muslim", 1883, "من حفظ عشر آيات", None),
    "mulk": ("q", 67, 1, 1),
    "hifz": ("q", 54, 17, 17),
    "azkar": ("q", 33, 41, 42),
    "sleep": ("q", 13, 28, 28),
    "istighfar": ("h", "muslim", 6858, "إنه ليغان", None),
    "salawat": ("h", "muslim", 912, "من صلى علي واحدة", None),
    "hawqala": ("h", "bukhari", 6384, "ألا أدلك على كلمة هي كنز", None),
    "subhan": ("h", "bukhari", 6405, "من قال سبحان الله وبحمده", None),
    "tahlil": ("h", "bukhari", 6403, "من قال لا إله إلا الله", None),
    "fast": ("h", "muslim", 2747, "وسئل عن صوم يوم الاثنين", "أنزل علي فيه"),
    "bidh": ("h", "bukhari", 1981, "أوصاني خليلي", None),
    "tongue": ("q", 50, 18, 18),
    "noswear": ("h", "bukhari", 48, "سباب المسلم", None),
    "gossip": ("q", 49, 12, 12),
    "anger": ("h", "bukhari", 6116, "أن رجلا", "لا تغضب"),
    "patience": ("q", 2, 153, 153),
    "smile": ("h", "muslim", 6690, "لا تحقرن", None),
    "truth": ("h", "muslim", 6639, "عليكم بالصدق", "يهدي إلى الجنة"),
    "harm": ("h", "muslim", 153, "الإيمان بضع", None),
    "parents": ("q", 17, 24, 24),
    "rahim": ("h", "bukhari", 5986, "من أحب أن يبسط", None),
    "sadaqa": ("h", "bukhari", 1417, "اتقوا النار", None),
    "duaothers": ("h", "muslim", 6927, "ما من عبد مسلم", None),
    "gratitude": ("q", 14, 7, 7),
    "masjid": ("h", "bukhari", 645, "صلاة الجماعة تفضل", None),
    "witr": ("h", "bukhari", 998, "اجعلوا آخر صلاتكم", None),
    "adhan_reply": ("h", "muslim", 849, "إذا سمعتم المؤذن", "مثل ما يقول"),
    "wudu_sleep": ("h", "bukhari", 247, "إذا أتيت مضجعك", "على شقك الأيمن"),
    "juz": ("q", 2, 121, 121),
    "tadabbur": ("q", 38, 29, 29),
    "listen": ("q", 7, 204, 204),
    "kalimatan": ("h", "bukhari", 6406, "كلمتان خفيفتان", None),
    "baqiyat": ("h", "muslim", 5601, "أحب الكلام إلى الله أربع", "والله أكبر"),
    "yunus": ("q", 21, 87, 88),
    "eyes": ("q", 24, 30, 30),
    "nophone": ("q", 23, 1, 3),
    "kindword": ("h", "bukhari", 2989, "والكلمة الطيبة صدقة", "الكلمة الطيبة صدقة"),
    "forgive": ("q", 24, 22, 22),
    "feed": ("h", "bukhari", 12, "تطعم الطعام", None),
    "neighbor": ("h", "bukhari", 6015, "ما زال جبريل", None),
    "secret": ("h", "bukhari", 1423, "ورجل تصدق بصدقة فأخفاها", "ما تنفق يمينه"),
}

MARKS = re.compile("[ً-ٰٟـۖ-ۭ‌-‏]")


def norm_map(s):
    """Normalized text plus, for each of its characters, the index in the original."""
    out, idx = [], []
    for i, ch in enumerate(s):
        if MARKS.match(ch):
            continue
        ch = {"أ": "ا", "إ": "ا", "آ": "ا", "ٱ": "ا", "ى": "ي", "ة": "ه", "ـ": ""}.get(ch, ch)
        for c in ch:
            out.append(c)
            idx.append(i)
    return "".join(out), idx


def norm(s):
    return norm_map(s)[0]


def cut(text, start, end):
    n, idx = norm_map(text)
    a = n.find(norm(start))
    assert a >= 0, f"start not found: {start}"
    if end:
        b = n.find(norm(end), a)
        assert b >= 0, f"end not found: {end}"
        stop = idx[b + len(norm(end)) - 1] + 1
        while stop < len(text) and MARKS.match(text[stop]):  # keep the last letter's harakat
            stop += 1
    else:
        q = text.find('"', idx[a])
        stop = q if q >= 0 else len(text)
    t = re.sub('[\u200e\u200f"]', "", text[idx[a]:stop])  # direction marks and inner quote marks
    return re.sub(r"\s+", " ", t).strip(" ،.")


quran = json.loads((A / "quran/hafs.json").read_text(encoding="utf-8"))
books = {b: {h[0]: h[1] for h in json.loads((A / f"hadith/{b}.json").read_text(encoding="utf-8"))} for b in BOOK_AR}
out = {}
for key, s in SPEC.items():
    if s[0] == "q":
        _, su, a, b = s
        sura = quran[su - 1]
        out[key] = {"t": " ".join(sura[1][a - 1:b]), "r": f"سورة {sura[0]} {a if a == b else f'{a}-{b}'}", "q": 1}
    else:
        _, bk, num, start, end = s
        out[key] = {"t": cut(books[bk][num], start, end), "r": f"{BOOK_AR[bk]} - رقم {num}", "q": 0}
(A / "motivations.json").write_text(json.dumps(out, ensure_ascii=False, indent=0), encoding="utf-8")
print(len(out), "motivations")
