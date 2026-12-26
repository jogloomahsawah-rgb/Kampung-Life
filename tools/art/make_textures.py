"""Tekstur permukaan: semuanya dibuat dari noise, tanpa berkas pihak lain.
Tiap PNG = (normal x, normal y, terang, kasar); warna diberikan oleh shader.
Pakai: python3 tools/art/make_textures.py"""
import numpy as np, os
from PIL import Image
from scipy import ndimage as nd
N = 512
OUT = os.path.join(os.path.dirname(__file__), '../../assets/world/')
rng = np.random.default_rng(4)
yy, xx = np.mgrid[0:N, 0:N] / N

def noise(scale, power=1.6, seed=None, aniso=(1, 1)):
    """Noise berulang mulus lewat FFT; scale = ukuran gumpalan terbesar (piksel)."""
    r = np.random.default_rng(seed) if seed is not None else rng
    f = np.fft.fft2(r.normal(size=(N, N)))
    ky, kx = np.meshgrid(np.fft.fftfreq(N) * aniso[1], np.fft.fftfreq(N) * aniso[0], indexing='ij')
    k = np.hypot(kx, ky)
    amp = np.where(k > 1.0 / scale, 1 / np.maximum(k, 1e-6) ** power, 0)
    a = np.fft.ifft2(f * amp).real
    return (a - a.mean()) / a.std()

def blur(a, s): return nd.gaussian_filter(a, s, mode='wrap')
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def save(name, height, lum, rough, strength):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    l = np.sqrt(dx * dx + dy * dy + 1)
    img = np.stack([-dx / l * .5 + .5, dy / l * .5 + .5, np.clip(lum, 0, 1), np.clip(rough, 0, 1)], -1)
    q = np.round(img * 63) / 63  # kuantisasi halus supaya PNG kecil
    Image.fromarray((q * 255).astype('uint8'), 'RGBA').save(OUT + name + '.png', optimize=True)

def cracks(cells, seed, width):
    r = np.random.default_rng(seed); p = r.random((cells, 2)) * N
    p = np.concatenate([p + [i * N, j * N] for i in (-1, 0, 1) for j in (-1, 0, 1)])
    from scipy.spatial import cKDTree
    w = noise(120, 2, seed) * 5
    q = np.stack([yy * N + w, xx * N + np.roll(w, 99, 0)], -1)
    d, _ = cKDTree(p).query(q, k=2)
    return 1 - ss(0, width, d[..., 1] - d[..., 0])

def asphalt():
    grit = blur(rng.normal(size=(N, N)), .8); grit /= grit.std()
    big = noise(300, 1.8)
    c = cracks(9, 3, 3.2) * ss(-.1, 1.0, noise(200, 2, 8))
    patch = ss(.9, 1.05, noise(260, 2.6, 5))
    save('asphalt', grit * .5 - c * 5 + patch, .5 + grit * .085 + big * .05 - c * .3 - patch * .12, .82 + grit * .05 - patch * .1, .28)

def paving():
    # Konblok bata susun bergeser.
    rows, cols = 16, 8
    v = yy * rows; r = np.floor(v); u = xx * cols + (r % 2) * .5
    fu, fv = u % 1, v % 1
    e = np.minimum(np.minimum(fu, 1 - fu) * 2, np.minimum(fv, 1 - fv))
    h = ss(.02, .16, e)
    tone = np.random.default_rng(2).random((rows, cols + 1))[r.astype(int) % rows, np.floor(u).astype(int) % cols]
    g = blur(rng.normal(size=(N, N)), 1); g /= g.std()
    save('paving', h * 3 + g * .12, .32 + h * .22 + (tone - .5) * .16 + noise(200) * .035 + g * .025, .85 - h * .1, .45)

def grass():
    a = noise(60, 1.0, 11, (1, .45)); b = noise(400, 2.2, 12); c = noise(18, .6, 13)
    save('grass', a * .6 + c * .4, .5 + a * .1 + b * .05 + c * .07, .95 + 0 * a, .55)

def soil():
    a = noise(200, 1.6, 21); g = noise(10, .5, 22); st = ss(1.7, 2.2, blur(rng.normal(size=(N, N)), 3) / blur(rng.normal(size=(N, N)), 3).std())
    save('soil', a * .6 + g * .35 + st * 2, .5 + a * .07 + g * .05 + st * .12, .95 - st * .1, .35)

def plaster():
    a = noise(400, 1.9, 31); g = noise(12, .5, 32)
    streak = noise(200, 1.7, 33, (.12, 1.0)) if False else noise(260, 1.6, 33, (1, 9))
    save('plaster', a * .5 + g * .22, .78 + a * .035 + g * .02 - ss(.8, 2.4, streak) * .12, .85 + g * .03, .22)

def concrete():
    a = noise(300, 1.7, 41); g = noise(8, .4, 42)
    save('concrete', a * .5 + g * .3, .66 + a * .07 + g * .035, .85 + 0 * a, .28)

def tile():
    # Genteng: lengkung arah x, tumpukan arah y.
    rows, cols = 8, 10
    u, v = xx * cols % 1, yy * rows % 1
    h = np.sin(u * np.pi) ** .7 * 1.0 + v * .9
    r, c = np.floor(yy * rows).astype(int), np.floor(xx * cols).astype(int)
    tone = np.random.default_rng(5).random((rows, cols))[r, c]
    lum = .42 + .28 * np.sin(u * np.pi) ** .6 + (tone - .5) * .2 + noise(200, 1.6, 51) * .05 - ss(.88, 1, v) * .25
    save('tile', blur(h, .8) * 9, lum, .75 + tone * .1, .22)

def zinc():
    w = np.sin(xx * 2 * np.pi * 16)
    rust = ss(.6, 2, noise(300, 1.8, 61))
    save('zinc', w * 4, .68 + w * .12 - rust * .25 + noise(100, 1.4, 62, (1, 6)) * .03, .45 + rust * .4, .2)

def wood():
    planks = 5; v = yy * planks; e = np.minimum(v % 1, 1 - v % 1); gap = 1 - ss(.0, .05, e)
    tone = np.random.default_rng(6).random(planks)[np.floor(v).astype(int)]
    g = noise(220, 1.3, 71, (12, 1)); g2 = noise(60, .9, 72, (14, 1))
    save('wood', g2 * .4 - gap * 5, .55 + g * .06 + g2 * .05 + (tone - .5) * .18 - gap * .35, .8 + g * .04, .3)

def bark():
    g = noise(90, 1.0, 81, (1, 5.0)); h = noise(20, .7, 82, (1, 2.5))
    save('bark', g + h * .5, .5 + g * .13 + h * .06, .95 + 0 * g, .5)

def fabric():
    w = (np.sin(xx * 2 * np.pi * 128) + np.sin(yy * 2 * np.pi * 128)) * .5
    f = noise(300, 2.3, 91)
    save('fabric', f * 4 + w * .25, .72 + f * .05 + w * .03, .92 + 0 * f, .2)

def noise_map():
    a, b = noise(500, 1.8, 101), noise(120, 1.5, 102)
    c, d = noise(500, 2.4, 103), noise(40, 1.0, 104)
    img = np.stack([np.clip(q * .17 + .5, 0, 1) for q in (a, b, c, d)], -1)
    Image.fromarray((img * 255).astype('uint8')[::2, ::2], 'RGBA').save(OUT + 'noise.png', optimize=True)

for f in (asphalt, paving, grass, soil, plaster, concrete, tile, zinc, wood, bark, fabric, noise_map): f()
