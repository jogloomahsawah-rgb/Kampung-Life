#!/usr/bin/env python3
"""Papan nama tiap kota: tools/art/papan/<id>.png (1024x640), lalu dikemas tools/panggang_kota.gd.
Baris 1-2: pasar, balai desa, SD, mal (512x128). Baris 3: baliho wisata dan nama kota (512x256). Baris 4: masjid (512x128).
Pasar dan masjid memakai nama asli dari data/kota/<id>.json.
Jalankan dari akar repo: python3 tools/art/papan_kota.py"""
import json, re
from PIL import Image, ImageDraw, ImageFont
FONT = 'assets/fonts/PlusJakartaSans-800.ttf'

def fit(img, box, text, color, squeeze=1.0):
    """Tulis teks memenuhi kotak; squeeze < 1 membuat huruf lebih ramping."""
    x0, y0, x1, y1 = box
    f = ImageFont.truetype(FONT, 160)
    l, t, r, b = f.getbbox(text)
    layer = Image.new('L', (r - l + 8, b - t + 8))
    ImageDraw.Draw(layer).text((4 - l, 4 - t), text, font=f, fill=255)
    w, h = layer.size
    s = min((y1 - y0) / h, (x1 - x0) / (w * squeeze))
    size = (max(1, int(w * s * squeeze)), max(1, int(h * s)))
    layer = layer.resize(size, Image.LANCZOS)
    img.paste(Image.new('RGB', size, color), (int((x0 + x1 - size[0]) / 2), int((y0 + y1 - size[1]) / 2)), layer)

def cell(text, sub, bg, fg, squeeze=0.72, bar=None):
    im = Image.new('RGB', (512, 128), bg)
    if bar:
        ImageDraw.Draw(im).rectangle((0, 110, 512, 128), fill=bar)
    fit(im, (22, 16, 490, 78 if sub else 104), text, fg, squeeze)
    if sub:
        fit(im, (22, 84, 490, 104), sub, fg, 0.95)
    return im

def board(scene, name, sub, color):
    im = Image.new('RGB', (512, 256))
    d = ImageDraw.Draw(im)
    top, low = {'laut': ('#7cc8ee', '#1c6fa8'), 'gunung': ('#8fd0e8', '#3a8f78'), 'gedung': ('#f0a35a', '#6b3f7a')}[scene]
    a, b = [tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) for c in (top, low)]
    for y in range(256):
        d.line((0, y, 512, y), fill=tuple(int(a[i] + (b[i] - a[i]) * y / 255) for i in range(3)))
    d.ellipse((330, 40, 450, 160), fill='#ffd24a')
    if scene == 'gunung':
        d.polygon([(240, 256), (360, 90), (430, 180), (470, 130), (512, 200), (512, 256)], fill='#1f6b4a')
    elif scene == 'laut':
        for i in range(4):
            d.rectangle((0, 190 + i * 18, 512, 196 + i * 18), fill='#2f8fc4')
        d.polygon([(340, 178), (460, 178), (440, 206), (360, 206)], fill='#7a3f24')
        d.polygon([(398, 90), (398, 172), (448, 172)], fill='#fff6e0')
    else:
        for i, h in enumerate([90, 150, 120, 180, 110, 160]):
            d.rectangle((300 + i * 36, 256 - h, 330 + i * 36, 256), fill='#3b2f52')
    fit(im, (24, 40, 330, 120), name, '#fffbe8', 0.75)
    fit(im, (24, 140, 300, 182), sub, '#ffe27a', 0.85)
    return im

src = open('scripts/kota.gd').read()
for id, nama, desa, alam, warna in re.findall(r'"(\w+)": \{"nama": "([^"]+)".*?"desa": "([^"]+)".*?"alam": "(\w*)", "warna": "(#\w+)"', src, re.S):
    if id == 'sukaraja':
        continue
    N, D = nama.upper(), desa.upper()
    asli = json.load(open(f'data/kota/{id}.json'))['nama']
    im = Image.new('RGB', (1024, 640), '#1c6b4c')
    im.paste(cell(asli.get('Pasar Desa', 'Pasar ' + nama).upper(), 'Sayur • Buah • Sembako', '#1f6b3a', '#ffe27a', bar='#ffe27a'), (0, 0))
    im.paste(cell(asli.get('Masjid', 'Masjid Al-Ikhlas').upper(), '', '#1c6b4c', '#f4e3a4', 0.85), (0, 512))
    im.paste(cell('BALAI DESA ' + D.replace('KAMPUNG ', ''), 'Melayani Sepenuh Hati', '#f4f1e6', '#8c1d18', 0.9), (512, 0))
    im.paste(cell('SD NEGERI 1 ' + D, 'Tut Wuri Handayani', '#a51e1e', '#ffffff', 0.9), (0, 128))
    im.paste(cell('MAL ' + N, '', '#e9e6df', '#d3161c', bar='#d3161c'), (512, 128))
    im.paste(board(alam or 'gunung', 'WISATA', nama, warna), (0, 256))
    city = Image.new('RGB', (512, 256), warna)
    d = ImageDraw.Draw(city)
    for i in range(-8, 24):
        d.line((i * 40, 0, i * 40 + 256, 256), fill=tuple(min(255, int(int(warna[k:k + 2], 16) * 1.12)) for k in (1, 3, 5)), width=14)
    fit(city, (40, 60, 472, 196), N, '#fffbe8', 0.72)
    im.paste(city, (512, 256))
    im.save(f'tools/art/papan/{id}.png', optimize=True)
