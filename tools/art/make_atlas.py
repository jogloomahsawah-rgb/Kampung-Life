"""assets/world/papan.png (papan nama, etalase, spanduk) dan daun.png (kartu daun).
Pakai: python3 make_atlas.py <folder ttf>   Font: Anton, Lobster, Plus Jakarta Sans (OFL)."""
import sys, os, math, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import numpy as np
F = sys.argv[1]; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/world/')
R = random.Random(62)
A, L, J = 'anton-latin-400-normal', 'lobster-latin-400-normal', 'plus-jakarta-sans-latin-800-normal'
def font(n, s): return ImageFont.truetype(f'{F}/{n}.ttf', s)
def fit(d, text, name, box, fill, anchor='mm', stroke=0, sc=None):
    x0, y0, x1, y1 = box; s = int((y1 - y0) * 1.1)
    while s > 6:
        f = font(name, s); b = d.textbbox((0, 0), text, font=f, stroke_width=stroke)
        if b[2] - b[0] <= x1 - x0 and b[3] - b[1] <= y1 - y0: break
        s -= 1
    d.text(((x0 + x1) / 2 - (b[0] + b[2]) / 2, (y0 + y1) / 2 - (b[1] + b[3]) / 2), text, font=f, fill=fill, stroke_width=stroke, stroke_fill=sc)
W, H = 2048, 2048
img = Image.new('RGB', (W, H), '#888')
# --- 32 papan 512x128: baris 0..7, 4 kolom. Nama tempat dulu (urutan dipakai KLVillageBuilder.SIGNS). ---
SIGNS = [
 ('WARUNG MAKAN BU SRI', 'Nasi Rames • Soto • Es Teh', '#c8321f', '#fff3d0', L), ('PASAR SUKARAJA', 'Sayur • Buah • Sembako', '#1f6b3a', '#ffe27a', A),
 ('BALAI DESA SUKAMAJU', 'Melayani Sepenuh Hati', '#f4f1e6', '#8c1d18', J), ('BENGKEL MAJU MOTOR', 'Servis • Ganti Oli • Tambal Ban', '#16365f', '#ffd21f', A),
 ('EKSPEDISI KILAT', 'Kirim Paket Seluruh Nusantara', '#e8590c', '#ffffff', A), ('PENGGILINGAN PADI', 'Sri Rejeki', '#e9dcb8', '#5a3a1c', J),
 ('SD NEGERI 1 SUKAMAJU', 'Tut Wuri Handayani', '#a51e1e', '#ffffff', J), ('MAL SUKARAJA', '', '#e9e6df', '#d3161c', A),
 ('WARUNGKU', 'Sembako • Kopi • Pulsa', '#1d7a6c', '#fff7dc', L), ('MASJID AL-IKHLAS', '', '#1c6b4c', '#f4e3a4', J),
 ('TOKO BERKAH', 'Grosir & Eceran', '#d9a514', '#3a1c08', A), ('APOTEK SEHAT', 'Buka 24 Jam', '#ffffff', '#0d8a4a', J),
 ('ROTI & KUE MEKAR', 'Tiap Hari Hangat', '#f3d9a4', '#8a3a12', L), ('RM. PADANG SALERO', 'Rendang • Gulai • Ayam Pop', '#8e1616', '#ffd95a', A),
 ('KONTER PULSA JAYA', 'HP • Servis • Aksesori', '#e01f64', '#ffffff', J), ('FOTOKOPI & ATK', 'Print • Jilid • Laminating', '#ffe100', '#13294b', J),
 ('LAUNDRY KILAT', 'Kiloan • Satuan • Express', '#33a7dd', '#ffffff', L), ('BAKSO PAK KUMIS', 'Urat • Telur • Mercon', '#f6f0dc', '#c0201a', A),
 ('BARBERSHOP 62', 'Potong Rambut Pria', '#14161a', '#e8b64a', A), ('TOKO BANGUNAN MITRA', 'Semen • Cat • Besi • Keramik', '#1b4c9b', '#ffffff', J),
 ('KOPI TETANGGA', 'Kopi Susu • Roti Bakar', '#2b1a12', '#f0ddc0', L), ('SUKAMART', 'Belanja Hemat Tiap Hari', '#d8232a', '#ffffff', J),
 ('MIE AYAM GAJAH', 'Pangsit • Bakso • Es Jeruk', '#ffb300', '#7a1208', A), ('OPTIK TERANG', 'Kacamata & Lensa', '#0f5d73', '#ffffff', J),
 ('TOKO EMAS MULIA', 'Jual • Beli • Terima Gadai', '#7c1028', '#ffd76a', L), ('KLINIK HARAPAN', 'Dokter Umum & Gigi', '#eef6f7', '#1470a8', J),
 ('BUTIK KARTIKA', 'Batik & Kebaya', '#5b2a6e', '#ffe9f3', L), ('ES TEH JUMBO 3000', '', '#0d9a68', '#fff59a', A),
 ('PECEL LELE LAMONGAN', 'Lele • Ayam • Bebek', '#1766c2', '#fff04d', A), ('MARTABAK BANGKA', 'Manis & Telor', '#f4d21c', '#c51a1a', L),
 ('SATE MADURA', 'Pak Slamet', '#b8161a', '#fff3c8', A), ('KOPERASI SEJAHTERA', 'Simpan Pinjam', '#dfe9e0', '#165b33', J)]
for i, (a, b, bg, fg, fn) in enumerate(SIGNS):
    c = Image.new('RGB', (512, 128), bg); d = ImageDraw.Draw(c)
    if i % 3 == 0: d.rectangle([5, 5, 506, 122], outline=fg, width=4)
    elif i % 3 == 1: d.rectangle([0, 108, 512, 128], fill=fg)
    x0 = 22
    if i % 4 == 1 and b:
        d.ellipse([18, 22, 96, 100], fill=fg); fit(d, a[0], fn, (34, 34, 80, 88), bg); x0 = 108
    fit(d, a, fn, (x0, 14, 490, 80 if b else 108), fg)
    if b: fit(d, b, J, (x0 + 10, 84, 480, 105), fg if i % 3 != 1 else fg)
    img.paste(c, (i % 4 * 512, i // 4 * 128))
# --- 16 etalase 256x256: baris y=1024..1535, 8 kolom x 2 baris ---
PAL = ['#d8352a', '#f2b51d', '#2d7fc4', '#38a05a', '#f2f2ec', '#e67a22', '#8a4fb0', '#f28aa8', '#1fb3b0', '#6b3f22']
def shade(c, k): c = c.lstrip('#'); return tuple(min(255, int(int(c[i:i + 2], 16) * k)) for i in (0, 2, 4))
def shop(kind):
    c = Image.new('RGB', (256, 256), '#d9cfb8'); d = ImageDraw.Draw(c)
    for y in range(256): d.line([(0, y), (256, y)], fill=shade('#fff0cf', .95 - .45 * abs(y - 70) / 190))
    d.rectangle([0, 0, 256, 20], fill='#8d8676'); [d.rectangle([k, 6, k + 60, 13], fill='#fffef4') for k in (20, 100, 180)]
    d.polygon([(0, 256), (0, 214), (256, 214), (256, 256)], fill='#9a8f80')
    if kind in (0, 1, 2):
        for row in range(5):
            y = 34 + row * 36; d.rectangle([4, y + 28, 252, y + 32], fill='#ece7da'); x = 8
            while x < 244:
                w = R.choice([9, 11, 14, 18]); col = R.choice(PAL); h = R.randint(14, 25)
                for k in range(R.randint(1, 3)):
                    if x + w < 250: d.rectangle([x, y + 28 - h, x + w - 2, y + 27], fill=shade(col, R.uniform(.7, 1))); d.rectangle([x + 1, y + 28 - h // 2, x + w - 3, y + 28 - h // 2 + 3], fill='#fff')
                    x += w
        if kind == 1: d.rectangle([20, 176, 150, 256], fill='#b9322a'); d.rectangle([20, 170, 150, 180], fill='#eee'); d.rectangle([110, 140, 140, 170], fill='#33383d')
    elif kind == 3:  # baju
        for row in (0, 1):
            y = 40 + row * 88; d.line([(8, y), (248, y)], fill='#555', width=3)
            for k in range(9):
                col = R.choice(PAL); x = 12 + k * 27; d.polygon([(x, y + 6), (x + 8, y + 3), (x + 16, y + 3), (x + 24, y + 6), (x + 26, y + 24), (x + 21, y + 26), (x + 21, y + 66), (x + 3, y + 66), (x + 3, y + 26), (x - 2, y + 24)], fill=shade(col, R.uniform(.7, 1)))
    elif kind == 4:  # rumah makan: tumpukan piring di kaca
        d.rectangle([0, 60, 256, 190], fill='#f7ead0')
        for row in range(3):
            for k in range(6):
                x, y = 8 + k * 42, 74 + row * 40; d.ellipse([x, y, x + 38, y + 20], fill='#fff'); d.ellipse([x + 5, y + 2, x + 33, y + 15], fill=R.choice(['#8a3a12', '#c2571a', '#5e7d2a', '#d8941f', '#a32a16']))
        d.rectangle([0, 190, 256, 256], fill='#a4232a')
    elif kind == 5:  # konter
        d.rectangle([0, 150, 256, 256], fill='#e8f0f4')
        for k in range(24): x, y = 10 + k % 8 * 30, 160 + k // 8 * 30; d.rectangle([x, y, x + 13, y + 23], fill='#16181c'); d.rectangle([x + 1, y + 2, x + 12, y + 20], fill=R.choice(PAL))
        for k in range(8): d.rectangle([8 + k * 31, 36, 34 + k * 31, 136], fill=shade(R.choice(PAL), .9))
    elif kind in (6, 7):  # pintu gulung
        for y in range(0, 256, 9): d.rectangle([0, y, 256, y + 8], fill=shade('#7f96a4' if kind == 6 else '#a9a294', .75 + .25 * (y % 18 == 0))); d.line([(0, y), (256, y)], fill='#4b555c')
        d.rectangle([110, 225, 146, 234], fill='#333')
    elif kind in (8, 9, 10):  # jendela kantor/rumah
        c = Image.new('RGB', (256, 256)); d = ImageDraw.Draw(c); top = ['#5d7f96', '#476173', '#7a95a3'][kind - 8]
        for y in range(256): d.line([(0, y), (256, y)], fill=shade(top, 1.25 - y / 256 * .8))
        if kind == 9: [d.polygon([(0, 0), (90 - q * 8, 0), (40 - q * 4, 256), (0, 256)], fill=shade('#d9c7a4', .8 - q * .05)) for q in range(5)]; [d.polygon([(256, 0), (166 + q * 8, 0), (216 + q * 4, 256), (256, 256)], fill=shade('#d9c7a4', .8 - q * .05)) for q in range(5)]
        if kind == 10: [d.rectangle([0, y, 256, y + 5], fill=shade('#dfe5e6', .9)) for y in range(0, 256, 14)]
        d.polygon([(40, 0), (110, 0), (10, 256), (-60, 256)], fill=shade(top, 1.5)) if kind == 8 else None
    elif kind == 11:  # ventilasi/roster
        d.rectangle([0, 0, 256, 256], fill='#d9d2c2')
        for y in range(4):
            for x in range(4): a, b = x * 64, y * 64; d.rectangle([a + 6, b + 6, a + 57, b + 57], fill='#4a4640'); d.polygon([(a + 32, b + 6), (a + 57, b + 32), (a + 32, b + 57), (a + 6, b + 32)], fill='#d9d2c2'); d.ellipse([a + 22, b + 22, a + 42, b + 42], fill='#4a4640')
    elif kind == 12:  # kafe
        d.rectangle([0, 0, 256, 256], fill='#3a261a'); [d.ellipse([x, 30, x + 26, 56], fill='#ffd98a') for x in (30, 115, 200)]
        d.rectangle([0, 150, 256, 256], fill='#6d4527'); [d.rectangle([16 + k * 30, 84, 36 + k * 30, 110], fill=R.choice(['#f3ead8', '#c98a4b', '#8b5a35'])) for k in range(8)]; d.rectangle([0, 110, 256, 114], fill='#c98a4b')
    elif kind == 13:  # obat
        for row in range(6):
            y = 30 + row * 32; d.rectangle([4, y + 24, 252, y + 27], fill='#fff')
            for k in range(17): d.rectangle([6 + k * 14, y + 24 - R.randint(9, 19), 17 + k * 14, y + 23], fill=R.choice(['#fff', '#39a36b', '#2d7fc4', '#e44', '#f3d24a']))
    elif kind == 14:  # lobi mal
        for y in range(256): d.line([(0, y), (256, y)], fill=shade('#ffe9bd', 1.02 - .3 * y / 256))
        for k in range(4): d.rectangle([k * 64 + 2, 30, k * 64 + 60, 200], fill=shade(R.choice(PAL), .75)); d.rectangle([k * 64 + 8, 60, k * 64 + 54, 196], fill='#fff3d6'); d.rectangle([k * 64 + 20, 100, k * 64 + 40, 196], fill=shade(R.choice(PAL), .9))
        d.rectangle([0, 200, 256, 256], fill='#cfc3ae')
    else:  # pintu kaca
        d.rectangle([0, 0, 256, 256], fill='#6f8d9c'); d.rectangle([122, 0, 134, 256], fill='#d5d9da'); [d.rectangle([x, 110, x + 6, 160], fill='#e8e8e8') for x in (108, 142)]; d.rectangle([0, 0, 256, 14], fill='#d5d9da')
    if kind in (0, 1, 2, 3, 4, 5, 12, 13):  # pantulan kaca dan kusen
        o = Image.new('L', (256, 256), 0); q = ImageDraw.Draw(o); q.polygon([(60, 0), (120, 0), (20, 256), (-40, 256)], fill=46); q.polygon([(180, 0), (198, 0), (98, 256), (80, 256)], fill=30)
        c = Image.composite(Image.new('RGB', (256, 256), '#dff0fa'), c, o); d = ImageDraw.Draw(c); [d.rectangle([x, 0, x + 4, 256], fill='#c9ced0') for x in (0, 126, 252)]
    return c
for i in range(16): img.paste(shop(i), (i % 8 * 256, 1024 + i // 8 * 256))
# --- 4 baliho 512x256 (y=1536) dan 4 mural/spanduk 512x256 (y=1792) ---
def board(lines, bg, bg2, deco):
    c = Image.new('RGB', (512, 256)); d = ImageDraw.Draw(c)
    for y in range(256): t = y / 255; d.line([(0, y), (512, y)], fill=tuple(int(a * (1 - t) + b * t) for a, b in zip(shade(bg, 1), shade(bg2, 1))))
    deco(d)
    for text, fn, box, col in lines: fit(d, text, fn, box, col, stroke=2 if fn != J else 0, sc=shade(bg2, .4))
    return c
def sun(d): d.ellipse([330, 40, 470, 180], fill='#ffd24a'); d.polygon([(250, 256), (360, 110), (430, 180), (470, 140), (560, 256)], fill='#20634a'); d.rectangle([0, 226, 512, 256], fill='#15402f')
def cup(d): d.polygon([(380, 60), (480, 60), (466, 236), (394, 236)], fill='#8a4a1c'); d.polygon([(384, 60), (476, 60), (474, 92), (387, 92)], fill='#f4e6cc'); d.line([(440, 80), (462, 12)], fill='#e23', width=8)
def house(d): d.polygon([(300, 130), (400, 60), (500, 130)], fill='#b03a26'); d.rectangle([320, 130, 480, 226], fill='#fdf4df'); d.rectangle([380, 160, 420, 226], fill='#7a4a28'); d.rectangle([335, 150, 365, 180], fill='#7fb4cc'); d.rectangle([435, 150, 465, 180], fill='#7fb4cc')
def phone(d): d.rounded_rectangle([385, 24, 485, 232], 14, fill='#111'); d.rectangle([392, 40, 478, 216], fill='#27c08a'); d.ellipse([410, 90, 460, 140], fill='#fff')
def flag(d): d.rectangle([0, 0, 512, 128], fill='#d3161c'); d.rectangle([0, 128, 512, 256], fill='#fff')
def leaves(d):
    for k in range(90): x, y, a = R.randint(0, 512), R.randint(0, 256), R.random() * 3; r = R.randint(12, 40); d.polygon([(x, y), (x + r * math.cos(a), y + r * math.sin(a)), (x + r * 1.7 * math.cos(a + .35), y + r * 1.7 * math.sin(a + .35))], fill=R.choice(['#1f8a6a', '#f2b51d', '#e2542a', '#f4e6cc', '#16526b']))
def batik(d):
    for x in range(-20, 530, 64):
        for y in range(-20, 280, 64):
            for q in range(4): r = 28 - q * 7; d.ellipse([x + 32 - r, y + 32 - r, x + 32 + r, y + 32 + r], outline='#e7c07a', width=3)
            d.line([(x, y), (x + 64, y + 64)], fill='#e7c07a', width=2); d.line([(x + 64, y), (x, y + 64)], fill='#e7c07a', width=2)
for i, c in enumerate([
    board([('WISATA', A, (20, 30, 300, 110), '#fff'), ('DESA SUKAMAJU', L, (20, 120, 310, 180), '#ffe27a')], '#4fb3e8', '#1c6fa8', sun),
    board([('ES KOPI', A, (20, 24, 350, 130), '#fff'), ('SUSU GULA AREN', J, (20, 140, 350, 180), '#ffd98a'), ('Rp 18 RIBU', A, (20, 190, 230, 236), '#fff')], '#6a3218', '#2a120a', cup),
    board([('GRIYA ASRI', A, (16, 30, 290, 110), '#fff7dc'), ('DP RINGAN, BISA KPR', J, (16, 124, 290, 160), '#ffe27a'), ('Dekat Alun-Alun', L, (16, 172, 280, 216), '#fff')], '#1f8a5a', '#0f4a38', house),
    board([('LOKER DESA', A, (16, 30, 370, 120), '#fff'), ('CARI KERJA DARI HP', J, (16, 134, 370, 174), '#c8ffe6'), ('GRATIS!', L, (16, 180, 200, 240), '#ffe27a')], '#143b63', '#0b1f38', phone),
    board([('DIRGAHAYU', A, (40, 18, 472, 112), '#fff'), ('INDONESIA', A, (40, 146, 472, 240), '#d3161c')], '#d3161c', '#ffffff', flag),
    board([('SUKARAJA', A, (40, 60, 472, 196), '#fffbe8')], '#e98a3a', '#c23b5a', leaves),
    board([], '#5a2a14', '#3a180c', batik),
    board([('GOTONG ROYONG', A, (30, 40, 482, 130), '#fffbe8'), ('Desa Kuat, Kota Hebat', L, (60, 150, 452, 216), '#ffe27a')], '#2f8f7b', '#1a5a6a', lambda d: [d.ellipse([x, 210, x + 60, 270], fill=R.choice(PAL)) for x in range(-10, 512, 44)])]):
    img.paste(c, (i % 4 * 512, 1536 + i // 4 * 256))
img.save(OUT + 'papan.png', optimize=True)

# --- Daun: 4 kartu 512x512 -> 1024x1024 (rimbun, pelepah kelapa, pisang, perdu berbunga) ---
S = 1024; lf = Image.new('RGBA', (S * 2, S * 2), (70, 95, 40, 0))
def leaf(d, x, y, a, l, w, col):
    p = [(x + math.cos(a) * l * t - math.sin(a) * w * s * math.sin(math.pi * t ** .8), y + math.sin(a) * l * t + math.cos(a) * w * s * math.sin(math.pi * t ** .8)) for s, ts in ((1, [k / 8 for k in range(9)]), (-1, [1 - k / 8 for k in range(9)])) for t in ts]
    d.polygon(p, fill=col + (255,)); d.line([(x, y), (x + math.cos(a) * l * .95, y + math.sin(a) * l * .95)], fill=shade('#%02x%02x%02x' % col, 1.25) + (255,), width=3)
def green(k): return (int(104 * k), int(132 * k), int(58 * k))
c = Image.new('RGBA', (S, S), (70, 95, 40, 0)); d = ImageDraw.Draw(c)
for ring in range(5):
    for k in range(64 - ring * 8):
        a = R.random() * 2 * math.pi; r = (S * .43) * (1 - ring * .17) * math.sqrt(R.random()); x, y = S / 2 + r * math.cos(a), S / 2 + r * math.sin(a) * .92
        leaf(d, x, y, a + R.uniform(-.9, .9), R.uniform(70, 120), R.uniform(15, 24), green(R.uniform(.55, .8) + ring * .11))
lf.paste(c, (0, 0))
c = Image.new('RGBA', (S, S), (90, 110, 45, 0)); d = ImageDraw.Draw(c); mid = S / 2  # pelepah: pangkal kiri -> ujung kanan
for k in range(74):
    t = k / 73; x = 20 + t * 950
    for s in (1, -1): l = 390 * math.sin(math.pi * (.12 + t * .82)) ** .7 + 20; leaf(d, x, mid, s * (1.12 - t * .62), l, 13, green(R.uniform(.75, 1.15)))
d.line([(0, mid), (985, mid)], fill=(150, 150, 80, 255), width=12); lf.paste(c, (S, 0))
c = Image.new('RGBA', (S, S), (90, 130, 45, 0)); d = ImageDraw.Draw(c)
leaf(d, 10, mid, 0, 1000, 215, (112, 150, 58))
for k in range(56): x = 60 + k * 15; [d.line([(x, mid), (x + 50, mid + s * 190 * math.sin(math.pi * (x / 1010) ** .8))], fill=(94, 130, 48, 255), width=2) for s in (1, -1)]
al = Image.new('L', (S, S), 0); q = ImageDraw.Draw(al); q.bitmap((0, 0), c.split()[3], fill=255)
for k in (9, 17, 26, 35, 41, 50): x = 60 + k * 15; s = R.choice((1, -1)); q.polygon([(x, mid + s * 60), (x + 64, mid + s * 260), (x + 88, mid + s * 260)], fill=0)
c.putalpha(al); d = ImageDraw.Draw(c); d.line([(0, mid), (1000, mid)], fill=(176, 196, 110, 255), width=16); lf.paste(c, (0, S))
c = Image.new('RGBA', (S, S), (80, 110, 45, 0)); d = ImageDraw.Draw(c)
for k in range(230): a = R.uniform(math.pi * 1.05, math.pi * 1.95); r = R.random() ** .6 * 430; leaf(d, mid + r * math.cos(a) * 1.05, S - 20 + r * math.sin(a) * 1.7, a + R.uniform(-.8, .8), R.uniform(80, 130), R.uniform(14, 22), green(R.uniform(.6, 1.2)))
lf.paste(c, (S, S))
a = np.array(lf.resize((1024, 1024), Image.LANCZOS)); a[..., 3] = np.where(a[..., 3] > 110, 255, a[..., 3])
# Warna daun disebar ke piksel kosong supaya tepinya tidak pucat.
from scipy import ndimage as nd
for x in (0, 512):
    for y in (0, 512):
        t = a[y:y + 512, x:x + 512]; i = nd.distance_transform_edt(t[..., 3] < 128, return_distances=False, return_indices=True); t[..., :3] = t[i[0], i[1], :3]
Image.fromarray(a, 'RGBA').save(OUT + 'daun.png', optimize=True)
