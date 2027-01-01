"""Menggambar ikon aplikasi HP dan ikon tombol ke assets/icons/*.svg: python3 tools/art/ikon.py"""
import math, pathlib

OUT = pathlib.Path(__file__).resolve().parents[2] / "assets/icons"
IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://assets/icons/%s.svg"

[params]

compress/mode=0
mipmaps/generate=true
process/fix_alpha_border=true
svg/scale=1.0
"""

gigi = "".join('<rect x="57" y="26" width="14" height="20" rx="4" fill="#fff" transform="rotate(%d 64 64)"/>' % a for a in range(0, 360, 45))

# nama: (warna atas, warna bawah, gambar)
APPS = {
    "quests": ("#ffb347", "#f0722b", '<rect x="34" y="32" width="60" height="70" rx="9" fill="#fff"/><rect x="48" y="24" width="32" height="17" rx="7" fill="#7a3410"/><path d="M44 58l6 6 10-11M44 80l6 6 10-11" fill="none" stroke="#f0722b" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/><path d="M68 60h16M68 82h16" stroke="#e7c3ad" stroke-width="6" stroke-linecap="round"/>'),
    "bag": ("#ff7d6b", "#d8384a", '<path d="M50 38v-4a14 14 0 0 1 28 0v4" fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round"/><path d="M33 62c0-16 11-26 25-26h12c14 0 25 10 25 26v30a11 11 0 0 1-11 11H44a11 11 0 0 1-11-11z" fill="#fff"/><path d="M33 64h62" stroke="#f4b5b4" stroke-width="5"/><rect x="45" y="73" width="38" height="22" rx="6" fill="#d8384a"/><rect x="59" y="57" width="10" height="16" rx="4" fill="#ffc81f"/>'),
    "travel": ("#63d68b", "#1f9d61", '<path d="M26 40l25-9v62l-25 9z" fill="#fff"/><path d="M51 31l26 9v62l-26-9z" fill="#cdeedb"/><path d="M77 40l25-9v62l-25 9z" fill="#fff"/><path d="M34 84c10-12 20 2 30-10" fill="none" stroke="#1f9d61" stroke-width="5" stroke-linecap="round" stroke-dasharray="2 10"/><path d="M78 76c-11-14-16-21-16-29a16 16 0 0 1 32 0c0 8-5 15-16 29z" fill="#ff5b4c"/><circle cx="78" cy="47" r="6" fill="#fff"/>'),
    "java": ("#4fb8ff", "#2166d8", '<rect x="28" y="28" width="72" height="64" rx="13" fill="#fff"/><rect x="36" y="41" width="56" height="25" rx="5" fill="#2166d8"/><path d="M64 41v25" stroke="#fff" stroke-width="5"/><rect x="50" y="32" width="28" height="5" rx="2.500" fill="#ffc81f"/><circle cx="43" cy="79" r="5.500" fill="#ffc81f"/><circle cx="85" cy="79" r="5.500" fill="#ffc81f"/><rect x="35" y="90" width="15" height="14" rx="5" fill="#fff"/><rect x="78" y="90" width="15" height="14" rx="5" fill="#fff"/><path d="M22 52v14M106 52v14" stroke="#fff" stroke-width="6" stroke-linecap="round"/>'),
    "build": ("#ffd24a", "#e79a10", '<g transform="rotate(-45 64 64)"><rect x="57" y="48" width="14" height="62" rx="6" fill="#8a4b1d"/><path d="M36 28h44c10 0 16 6 18 14l-18-3v13H36a6 6 0 0 1-6-6V34a6 6 0 0 1 6-6z" fill="#fff"/><path d="M36 28h10v24H36a6 6 0 0 1-6-6V34a6 6 0 0 1 6-6z" fill="#d9dee6"/></g>'),
    "jobs": ("#8f8bff", "#4b3fd0", '<path d="M49 42v-5a8 8 0 0 1 8-8h14a8 8 0 0 1 8 8v5" fill="none" stroke="#fff" stroke-width="7"/><rect x="25" y="42" width="78" height="56" rx="11" fill="#fff"/><path d="M25 62c24 12 54 12 78 0v8c-24 12-54 12-78 0z" fill="#c9c5f7"/><rect x="57" y="62" width="14" height="17" rx="4" fill="#ffc81f"/>'),
    "ventures": ("#ff86b3", "#d93a7c", '<rect x="32" y="56" width="64" height="44" rx="6" fill="#fff"/><path d="M34 28h60l9 25H25z" fill="#fff"/><path d="M25 53h15.600a7.800 9 0 0 1-15.600 0z" fill="#fff"/><path d="M49 28h10l-3 25H40zM69 28h10l9 25H72z" fill="#ffc81f"/><path d="M25 53a8 9 0 0 0 15.600 0 8 9 0 0 0 15.600 0 8 9 0 0 0 15.600 0 8 9 0 0 0 15.600 0 8 9 0 0 0 15.600 0z" fill="#b32661"/><rect x="41" y="72" width="20" height="28" rx="3" fill="#d93a7c"/><rect x="68" y="72" width="19" height="15" rx="3" fill="#f7bcd3"/>'),
    "bank": ("#3fd0c0", "#0d8a86", '<path d="M64 24l40 22v8H24v-8z" fill="#fff"/><circle cx="64" cy="42" r="6" fill="#0d8a86"/><path d="M36 60v24M55 60v24M73 60v24M92 60v24" stroke="#fff" stroke-width="10"/><rect x="26" y="88" width="76" height="12" rx="4" fill="#ffc81f"/>'),
    "property": ("#c58bff", "#8038d6", '<path d="M36 58h56v36a7 7 0 0 1-7 7H43a7 7 0 0 1-7-7z" fill="#fff"/><path d="M26 62l38-34 38 34" fill="none" stroke="#fff" stroke-width="11" stroke-linecap="round" stroke-linejoin="round"/><path d="M54 101V80a10 10 0 0 1 20 0v21z" fill="#8038d6"/><circle cx="64" cy="58" r="6.500" fill="#ffc81f"/>'),
    "messages": ("#74e07a", "#21a84a", '<path d="M40 30h48a16 16 0 0 1 16 16v24a16 16 0 0 1-16 16H62L42 102V86h-2a16 16 0 0 1-16-16V46a16 16 0 0 1 16-16z" fill="#fff"/><circle cx="45" cy="58" r="6" fill="#21a84a"/><circle cx="64" cy="58" r="6" fill="#21a84a"/><circle cx="83" cy="58" r="6" fill="#21a84a"/>'),
    "profile": ("#6fd3f2", "#1a86b8", '<circle cx="64" cy="48" r="20" fill="#fff"/><path d="M28 102c0-20 15-30 36-30s36 10 36 30z" fill="#fff"/><path d="M54 72l10 13 10-13" fill="none" stroke="#1a86b8" stroke-width="5" stroke-linejoin="round"/>'),
    "settings": ("#9aa7b8", "#4d5a6c", gigi + '<circle cx="64" cy="64" r="29" fill="#fff"/><circle cx="64" cy="64" r="12" fill="#4d5a6c"/>'),
    "phone": ("#4a5668", "#1c232e", '<rect x="39" y="20" width="50" height="88" rx="12" fill="#fff"/><rect x="45" y="31" width="38" height="62" rx="4" fill="#2c6fd6"/><rect x="50" y="37" width="12" height="12" rx="3.500" fill="#ffc81f"/><rect x="66" y="37" width="12" height="12" rx="3.500" fill="#4cc47a"/><rect x="50" y="54" width="12" height="12" rx="3.500" fill="#ff6a57"/><rect x="66" y="54" width="12" height="12" rx="3.500" fill="#fff"/><path d="M58 100h12" stroke="#8a95a5" stroke-width="4" stroke-linecap="round"/>'),
}

G = 'fill="none" stroke="#fff" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"'
# Ikon tombol: putih polos, diwarnai lewat tema.
GLYPHS = {
    "back": '<path d="M40 14L22 32l18 18" %s/>' % (G % 7),
    "close": '<path d="M17 17l30 30M47 17L17 47" %s/>' % (G % 7),
    "play": '<path d="M21 13l28 19-28 19z" fill="#fff" stroke="#fff" stroke-width="6" stroke-linejoin="round"/>',
    "plus": '<path d="M32 13v38M13 32h38" %s/>' % (G % 7),
    "undo": '<path d="M22 12L10 24l12 12M11 24h25a15 15 0 0 1 0 30H22" %s/>' % (G % 6.5),
    "cloud": '<path d="M19 50a13 13 0 0 1-1-26 17 17 0 0 1 32 4 11 11 0 0 1-1 22z" fill="#fff"/>',
    "shield": '<path d="M32 7l21 8v15c0 14-9 23-21 28C20 53 11 44 11 30V15z" fill="#fff"/><path d="M22 31l8 8 13-15" fill="none" stroke="#222a36" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/>',
    "save": '<path d="M32 8v29M20 27l12 12 12-12M11 43v6a6 6 0 0 0 6 6h30a6 6 0 0 0 6-6v-6" %s/>' % (G % 6.5),
    "exit": '<path d="M28 9H16a5 5 0 0 0-5 5v36a5 5 0 0 0 5 5h12M26 32h28M43 20l12 12-12 12" %s/>' % (G % 6.5),
    "lock": '<rect x="12" y="28" width="40" height="29" rx="7" fill="#fff"/><path d="M20 28v-7a12 12 0 0 1 24 0v7" %s/>' % (G % 6.5),
    "person": '<circle cx="32" cy="20" r="12" fill="#fff"/><path d="M9 56c0-14 10-20 23-20s23 6 23 20z" fill="#fff"/>',
    "run": '<circle cx="41" cy="11" r="6.500" fill="#fff"/><path d="M17 23l10-6 10 6-8 14 11 7-3 13M29 37l-5 9H11M37 23l6 8 9-2" %s/>' % (G % 6),
}

OUT.mkdir(exist_ok=True)
def write(name, size, body):
    (OUT / f"{name}.svg").write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 {size} {size}">{body}</svg>\n')
    (OUT / f"{name}.svg.import").write_text(IMPORT % name)

for name, (top, bottom, art) in APPS.items():
    write(name, 128, f'<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{top}"/><stop offset="1" stop-color="{bottom}"/></linearGradient></defs>'
          f'<rect x="2" y="2" width="124" height="124" rx="30" fill="url(#g)"/>{art}')
for name, art in GLYPHS.items():
    write("t_" + name, 64, art)
