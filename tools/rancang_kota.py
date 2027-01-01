#!/usr/bin/env python3
"""Merancang tata letak tiap kota dan menulis data/kota/<id>.json. Butuh numpy; Pillow hanya untuk --gambar.
   python3 tools/rancang_kota.py [id ...] [--gambar /tmp/peta]
Jaringan jalan berangkat dari susunan Sukaraja, lalu lebar kota, lekuk, arah, dan jalan tambahannya dibedakan.
Bangunan dicarikan tempat di tepi jalan tanpa bertumpuk. Setelah ini jalankan tools/bake_ground.gd."""
import json, math, os, sys
import numpy as np

AKAR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
# batas = letak batas desa-kota sebelum dicermin, x/z = cermin, lekuk = kelokan (desa, kota), tambah = jalan raya tambahan
KOTA = {
 "serang":     dict(benih=3,  batas=16,  x=0, z=1, lekuk=(8, 3), tambah=0),
 "jakarta":    dict(benih=11, batas=-22, x=1, z=0, lekuk=(6, 1), tambah=2),
 "bandung":    dict(benih=5,  batas=4,   x=0, z=1, lekuk=(10, 4), tambah=1),
 "cirebon":    dict(benih=8,  batas=12,  x=1, z=1, lekuk=(7, 2), tambah=0),
 "semarang":   dict(benih=14, batas=-6,  x=1, z=1, lekuk=(8, 3), tambah=1),
 "yogyakarta": dict(benih=21, batas=8,   x=1, z=0, lekuk=(7, 1), tambah=0),
 "solo":       dict(benih=17, batas=14,  x=0, z=0, lekuk=(9, 2), tambah=0),
 "surabaya":   dict(benih=9,  batas=-20, x=0, z=1, lekuk=(6, 1), tambah=2),
 "malang":     dict(benih=33, batas=10,  x=1, z=0, lekuk=(10, 4), tambah=0),
 "banyuwangi": dict(benih=26, batas=24,  x=0, z=0, lekuk=(10, 3), tambah=0),
}
SUNGAI = 4.0
V = lambda x, y: np.array([x, y], float)

def halus(pts):
    out = []
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        p = pts[i - 1] if i else a * 2 - b
        q = pts[i + 2] if i + 2 < len(pts) else b * 2 - a
        n = max(2, int(np.linalg.norm(a - b) / 3))
        for k in range(n):
            t = k / n
            out.append(.5 * (2 * a + (b - p) * t + (2 * p - 5 * a + 4 * b - q) * t * t + (3 * a - p - 3 * b + q) * t ** 3))
    return np.array(out + [pts[-1]])

def jarak(P, path):
    a, b = path[:-1], path[1:]
    d = b - a
    t = np.clip(((P[:, None] - a) * d).sum(2) / np.maximum((d * d).sum(1), 1e-9), 0, 1)
    return np.linalg.norm(P[:, None] - a - d * t[..., None], axis=2).min(1)

def arah(yaw):
    r = math.radians(yaw)
    return V(math.sin(r), math.cos(r))

def titik(at, yaw, size, n=6, tambah=0.0):
    f = arah(yaw); r = V(f[1], -f[0])
    u = np.linspace(-.5, .5, n)
    return np.array([at + r * (size[0] + tambah * 2) * i + f * (size[1] + tambah * 2) * j for i in u for j in u])

class Kota:
    def __init__(s, c, benih):
        s.c, s.rng = c, np.random.default_rng(benih)
        s.b = c["batas"]
        s.fase = s.rng.uniform(0, 6.28, 4)
        s.jalan(); s.kotak = []; s.tempat()

    def lengkung(s, x, y):
        b = s.b
        A = s.c["lekuk"][0] if x < b - 8 else s.c["lekuk"][1]
        A *= min(1.0, abs(x - (b + 2)) / 25)
        f = s.fase
        return V(x + A * math.sin(y * .045 + f[0]) * .8, y + A * math.sin(x * .05 + f[1]))

    def jalan(s):
        b = s.b
        d = lambda x, y: s.lengkung(-144 + (x + 144) * (b + 144) / 165., y)      # titik desa
        k = lambda x, y: s.lengkung(x + b - 21, y)                                # titik kota
        t0 = k(28, 19)
        J = [("raya", 7, 0, "asphalt", [d(-144,40), d(-122,39), d(-100,34), d(-70,40), d(-42,36), d(-18,28), d(6,21), t0]),
         ("utama", 16, 3.4, "asphalt", [t0, k(46,18), k(62,16), k(90,16), k(108,13)] + ([k(132,14), k(156,15), k(185,14)] if s.c["tambah"] else [k(150,8)])),
         ("masjid", 4.6, 0, "asphalt", [d(-70,40), d(-74,22), d(-66,6), d(-71,-12), d(-62,-30), d(-64,-52), d(-56,-72), d(-52,-96)]),
         ("gang1", 3, 0, "paving", [d(-66,6), d(-50,1), d(-36,7), d(-24,3), d(-14,-10)]),
         ("gang2", 3, 0, "paving", [d(-42,36), d(-39,21), d(-36,7)]),
         ("sawah", 3.2, 0, "dirt", [d(-71,-12), d(-92,-15), d(-108,-7), d(-117,12), d(-100,34)]),
         ("embung", 3.2, 0, "dirt", [d(-62,-30), d(-44,-34), d(-28,-30), d(-14,-10)]),
         ("kali", 3, 0, "dirt", [d(-14,-10), d(-10,8), d(-18,28)]),
         ("gilingan", 3.4, 0, "dirt", [d(-64,-52), d(-86,-52), d(-104,-38), d(-92,-15)]),
         ("gang3", 3, 0, "paving", [d(-70,40), d(-76,54), d(-60,64), d(-38,58), d(-24,62), d(-10,50), d(-18,28)]),
         ("jembatan", 3.4, 0, "paving", [d(-14,-10), d(3,-17), k(20,-25), k(28,-27)]),
         ("utara1", 8, 2.6, "asphalt", [k(46,18), k(45,-2), k(45,-31), k(44,-48), k(51,-66), k(50,-96)]),
         ("utara2", 8, 2.6, "asphalt", [k(90,16), k(92,-6), k(91,-31), k(92,-52), k(97,-96)]),
         ("lintang1", 7, 2.2, "asphalt", [k(28,-27), k(45,-31), k(68,-34), k(91,-31), k(112,-38)] + ([k(134,-34), k(158,-36), k(185,-34)] if s.c["tambah"] else [k(150,-34)])),
         ("lintang2", 7, 2.2, "asphalt", [k(51,-66), k(72,-57), k(92,-52), k(116,-60), k(150,-62)] + ([k(185,-60)] if s.c["tambah"] else [])),
         ("utara3", 7, 2.2, "asphalt", [k(108,13), k(114,-12), k(112,-38), k(116,-60)]),
         ("mal", 7, 2.2, "asphalt", [k(62,16), k(59,44), k(72,62), k(102,62), k(113,42), k(108,13)]),
         ("gang4", 3.4, 0, "paving", [k(59,44), k(46,53), k(25,50), k(20,36), t0])]
        if s.c["tambah"] >= 1:
            J.append(("utara4", 8, 2.6, "asphalt", [k(132,60), k(133,40), k(132,14), k(136,-10), k(134,-34)]))
        if s.c["tambah"] >= 2:
            J.append(("selatan", 7, 2.2, "asphalt", [k(102,62), k(116,64), k(132,60), k(156,58), k(185,60)]))
        s.J = J
        s.P = [halus(j[4]) for j in J]
        g = s.rng.uniform(-4, 4, 11)
        s.sungai = [V(x + b - 21 + e, y) for (x, y), e in zip([(8,-112),(4,-80),(-2,-54),(2,-34),(2,-17),(5,2),(4,21),(6,40),(1,60),(6,82),(4,112)], g)]
        s.S = halus(s.sungai)
        s.taman = dict(at=k(68.3, -10.5), yaw=0.0, size=(29.0, 25.0))

    def jalan_d(s, P, sisi=True):
        return np.min([jarak(P, p) - j[1] / 2 - (j[2] if sisi else 0) for j, p in zip(s.J, s.P)], 0)

    def bebas(s, at, yaw, size, jl=.5, antar=1.6, pintu=True):
        P = titik(at, yaw, size)
        if np.abs(P[:, 0]).max() > 124 or np.abs(P[:, 1]).max() > 72: return False
        for o in s.kotak:
            if np.linalg.norm(at - o["at"]) > (math.hypot(*size) + math.hypot(*o["size"])) / 2 + 8: continue
            for A, B in ((P, o), (titik(o["at"], o["yaw"], o["size"]), dict(at=at, yaw=yaw, size=size))):
                f = arah(B["yaw"]); r = V(f[1], -f[0]); q = A - B["at"]
                lx, ly = np.abs(q @ r) - B["size"][0] / 2, np.abs(q @ f) - B["size"][1] / 2
                if (np.maximum(lx, ly) < antar).any(): return False
            if "pintu" in o and np.linalg.norm(P - o["pintu"], axis=1).min() < 3.8: return False
            if pintu:
                f = arah(yaw); q = at + f * (size[1] / 2 + 1.2)
                fo = arah(o["yaw"]); ro = V(fo[1], -fo[0])
                if max(abs((q - o["at"]) @ ro) - o["size"][0] / 2, abs((q - o["at"]) @ fo) - o["size"][1] / 2) < 2.4: return False
        if s.jalan_d(P).min() < jl: return False
        return jarak(P, s.S).min() > SUNGAI + 2.4

    def taruh(s, nama, at, yaw, size, pintu=True):
        o = dict(at=at, yaw=yaw, size=size, nama=nama)
        if pintu: o["pintu"] = at + arah(yaw) * (size[1] / 2 + 1.2)
        s.kotak.append(o); return o

    def di_jalan(s, nama, size, sasaran, jalan=None, kota=False):
        best = None
        for j, p in zip(s.J, s.P):
            if j[0] == "jembatan" or (jalan and j[0] not in jalan): continue
            panjang = np.cumsum(np.r_[0, np.linalg.norm(np.diff(p, axis=0), axis=1)])
            for x in np.arange(6, panjang[-1] - 6, 2.0):
                i = min(np.searchsorted(panjang, x), len(p) - 2)
                m = p[i]
                if (m[0] > s.b) != kota or abs(m[0]) > 122 or abs(m[1]) > 70: continue
                t = (p[i + 1] - p[i]); t = t / np.linalg.norm(t)
                for sisi in (1, -1):
                    out = V(t[1], -t[0]) * sisi
                    for mundur in (.7, 1.6, 3.0, 5.0):
                        at = m + out * (j[1] / 2 + j[2] + mundur + size[1] / 2)
                        n = np.linalg.norm(at - sasaran) + mundur
                        if best and n >= best[0]: continue
                        yaw = math.degrees(math.atan2(-out[0], -out[1]))
                        if s.bebas(at, yaw, size): best = (n, at, yaw)
        if not best or best[0] > 75: raise ValueError(nama)
        return s.taruh(nama, best[1], best[2], size)

    def lahan(s, nama, size, sasaran, yaw=0.0, jl=.8, radius=60, antar=1.6, pintu=False, putar=(0, 90)):
        for r in np.arange(0, radius, 1.5):
            for a in s.rng.uniform(0, 6.28, 1 + int(r * 1.2)):
                at = sasaran + V(math.cos(a), math.sin(a)) * r
                for y in [yaw + p for p in putar]:
                    if s.b - 12 > at[0] and s.bebas(at, y, size, jl, antar, pintu): return s.taruh(nama, at, y, size, pintu)
        raise ValueError(nama)

    def tempat(s):
        b = s.b
        d = lambda x, y: s.lengkung(-144 + (x + 144) * (b + 144) / 165., y)
        k = lambda x, y: s.lengkung(x + b - 21, y)
        T = s.T = {}
        P = s.taman
        geser = [P["at"] + V(x, y) for x in np.arange(-4, 4.1, 1) for y in np.arange(-4, 4.1, 1)]
        ruang = [s.jalan_d(titik(q, 0, P["size"])).min() for q in geser]
        P["at"] = geser[int(np.argmax(ruang))]
        if max(ruang) < .05: raise ValueError("taman")
        s.taruh("taman", P["at"], 0.0, P["size"], False)
        T["Mal Sukaraja"] = s.di_jalan("mal", (30, 17), k(83, 37), ["utama"], True)
        T["Pasar Desa"] = s.di_jalan("pasar", (17, 9), k(38, 38), ["utama", "gang4", "mal"], True)
        T["Agen Ekspedisi"] = s.di_jalan("agen", (9, 8), k(33, -5), ["utama", "utara1", "lintang1"], True)
        T["Bengkel"] = s.di_jalan("bengkel", (10, 8), k(35, -36), ["lintang1", "utara1", "lintang2"], True)
        for o in s.kotak: o["size"] = (o["size"][0], o["size"][1])
        T["Masjid"] = s.di_jalan("masjid", (12, 11), d(-83, 13), ["masjid", "raya"])
        T["Sekolah"] = s.di_jalan("sekolah", (17, 7), d(-51, -45), ["masjid", "embung", "raya"])
        T["Balai Desa"] = s.di_jalan("balai", (11, 7), d(-57, -7), ["masjid", "gang1", "raya"])
        T["Warungku"] = s.di_jalan("warungku", (7.4, 6), d(-55, 28), ["raya", "gang2", "masjid"])
        T["Rumah"] = s.di_jalan("rumah", (8, 7), d(-28, 20), ["kali", "raya", "gang2", "gang1"])
        T["Warung Makan"] = s.di_jalan("warung", (9, 6.6), d(-31, 44), ["raya", "gang3"])
        T["Penggilingan"] = s.di_jalan("giling", (9.6, 7), d(-84, -41), ["gilingan", "sawah", "masjid"])
        T["Kandang"] = s.di_jalan("kandang", (9, 4), d(-97, -22), ["sawah", "gilingan", "masjid"])
        T["Embung"] = s.lahan("embung", (17, 12), d(-31, -48), 0, 1.6, pintu=True)
        s.petak = s.lahan("petak", (20.4, 5.6), d(-102, 6), 0, 1.0, 95, putar=(0,))
        s.H = [s.di_jalan("rumah%d" % i, z, d(*q)) for i, (z, q) in enumerate([((8.4, 7), (-47, 12)), ((8, 6.6), (-25, -6)), ((8.6, 6.8), (-43, -7))])]
        s.F = s.lahan("lapangan", (22, 12), d(-39, -20), 5, .8)
        s.C = s.lahan("voli", (12, 7), d(-13, -38), -10, .8)
        s.Z = []
        for i in range(900):
            if len(s.Z) == 12: break
            at = V(s.rng.uniform(-134, b - 35), s.rng.uniform(-84, 84)); z = (s.rng.uniform(11, 21), s.rng.uniform(8, 15))
            if at[0] > -60 and i < 500: continue
            y = s.rng.uniform(-14, 14)
            Q = titik(at, y, z)
            if np.abs(Q).max() > 140 or s.jalan_d(Q).min() < 1 or jarak(Q, s.S).min() < 9: continue
            if s.bebas_sawah(at, y, z): s.Z.append(s.taruh("sawah", at, y, z, False))
        if len(s.Z) < 7: raise ValueError("sawah")

    def bebas_sawah(s, at, yaw, size):
        P = titik(at, yaw, size)
        for o in s.kotak:
            for A, B in ((P, o), (titik(o["at"], o["yaw"], o["size"]), dict(at=at, yaw=yaw, size=size))):
                f = arah(B["yaw"]); r = V(f[1], -f[0]); q = A - B["at"]
                if (np.maximum(np.abs(q @ r) - B["size"][0] / 2, np.abs(q @ f) - B["size"][1] / 2) < 1.5).any(): return False
            if "pintu" in o and np.linalg.norm(P - o["pintu"], axis=1).min() < 4: return False
        return True

    def data(s):
        mx, mz = s.c["x"], s.c["z"]
        t = lambda p: [round(float(-p[0] if mx else p[0]), 2), round(float(-p[1] if mz else p[1]), 2)]
        def yaw(y):
            if mx: y = -y
            if mz: y = 180 - y
            return round((y + 180) % 360 - 180, 1)
        o = lambda e: dict(at=t(e["at"]), yaw=yaw(e["yaw"]), size=[float(x) for x in e["size"]])
        T = {n: o(e) for n, e in s.T.items()}
        T["Alun-alun"] = dict(at=t(s.taman["at"]), yaw=0.0, size=[3.4, 3.4])
        kiri = t(s.petak["at"]); kiri[0] = round(kiri[0] - 8.2, 2)
        return dict(batas=-s.b if mx else s.b, sisi=-1 if mx else 1,
            jalan=[dict(peran=j[0], w=j[1], side=j[2], kind=j[3], pts=[t(p) for p in j[4]]) for j in s.J],
            sungai=[t(p) for p in s.sungai], tempat=T, rumah=[o(h) for h in s.H], lapangan=o(s.F), voli=o(s.C),
            taman=o(s.taman), sawah=[o(z) for z in s.Z], petak=kiri)

def gambar(d, ke):
    from PIL import Image, ImageDraw
    K = 4; im = Image.new("RGB", (288 * K, 192 * K), "#7da65a"); g = ImageDraw.Draw(im)
    q = lambda p: ((p[0] + 144) * K, (p[1] + 96) * K)
    b = d["batas"]; g.rectangle([q((b, -96)), q((144, 96))] if d["sisi"] > 0 else [q((-144, -96)), q((b, 96))], fill="#a9a894")
    def rek(o, w):
        f = arah(o["yaw"]); r = V(f[1], -f[0]); a = V(*o["at"]); z = o["size"]
        g.polygon([q(a + r * z[0] / 2 * i + f * z[1] / 2 * j) for i, j in ((1, 1), (1, -1), (-1, -1), (-1, 1))], fill=w)
    g.line([q(p) for p in halus([V(*p) for p in d["sungai"]])], fill="#3f87b5", width=8 * K)
    rek(d["taman"], "#5c9a4a")
    for z in d["sawah"]: rek(z, "#c3cf5a")
    rek(d["lapangan"], "#93c46a"); rek(d["voli"], "#b58a58")
    for j in d["jalan"]: g.line([q(p) for p in halus([V(*p) for p in j["pts"]])], fill={"asphalt": "#444", "dirt": "#9a7448", "paving": "#b9a7a0"}[j["kind"]], width=int(j["w"] * K))
    for o in d["rumah"]: rek(o, "#cf7f5a")
    for n, o in d["tempat"].items(): rek(o, "#c33"); g.text(q(o["at"]), n, fill="white")
    im.save(ke)

if __name__ == "__main__":
    arg = sys.argv[1:]; folder = None
    if "--gambar" in arg: i = arg.index("--gambar"); folder = arg[i + 1]; del arg[i:i + 2]
    for nama in arg or KOTA:
        gagal = {}
        for coba in range(60):
            try: d = Kota(KOTA[nama], KOTA[nama]["benih"] * 100 + coba).data(); break
            except ValueError as e: gagal[str(e)] = gagal.get(str(e), 0) + 1
        else: print(nama, "GAGAL", gagal); continue
        json.dump(d, open(os.path.join(AKAR, "data/kota/%s.json" % nama), "w"), separators=(",", ":"))
        if folder: gambar(d, os.path.join(folder, nama + ".png"))
        print(nama, "percobaan", coba, gagal, "sawah", len(d["sawah"]))
