"""assets/people/kendaraan.glb: mobil keluarga, angkot, pikap, bus, skuter, sepeda. Hanya numpy.
Depan = +z, satuan meter. TEXCOORD_1.y = jenis bahan (lihat world.gdshader), warna putih fx 3 = cat yang bisa diganti."""
import numpy as np, json, struct, os
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/people/kendaraan.glb')
PAINT, GLASS, DARK, CHROME, RED, WHITE, RUBBER, AMBER = ((1, 1, 1), 3), ((.06, .08, .10), 4), ((.05, .05, .055), 0), ((.62, .64, .66), 4), ((.75, .04, .03), 5), ((1, .97, .88), 6), ((.03, .03, .032), 0), ((.95, .45, .05), 0)
class M:
    def __init__(s): s.t, s.c = [], []
    def quad(s, a, b, c, d, m): s.t += [[a, b, c], [a, c, d]]; s.c += [m, m]
    def loft(s, rings, mats, closed=False, caps=None, flip=False):
        """rings: daftar cincin titik; mats(i, j) memberi bahan tiap sisi."""
        n = len(rings[0]); e = n if closed else n - 1
        for i in range(len(rings) - 1):
            for j in range(e): k = (j + 1) % n; q = [rings[i][j], rings[i][k], rings[i + 1][k], rings[i + 1][j]]; s.quad(*(q[::-1] if flip else q), mats(i, j))
        if caps:
            for r, f in ((rings[0], 1), (rings[-1], 0)):
                c = np.mean(r, 0)
                for j in range(n): a, b = r[j], r[(j + 1) % n]; s.t.append([c, b, a] if bool(f) != flip else [c, a, b]); s.c.append(caps)
    def box(s, at, size, m, rot=0):
        a, z = np.array(at, float), np.array(size, float) / 2; c, q = np.cos(rot), np.sin(rot)
        def p(x, y, w): y, w = y * z[1], w * z[2]; return a + [x * z[0], y * c - w * q, y * q + w * c]
        for f in ([(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)], [(1,-1,-1),(-1,-1,-1),(-1,1,-1),(1,1,-1)], [(1,-1,1),(1,-1,-1),(1,1,-1),(1,1,1)], [(-1,-1,-1),(-1,-1,1),(-1,1,1),(-1,1,-1)], [(-1,1,1),(1,1,1),(1,1,-1),(-1,1,-1)], [(-1,-1,-1),(1,-1,-1),(1,-1,1),(-1,-1,1)]): s.quad(*[p(*q_) for q_ in f], m)
    def disc(s, at, r, w, m, n=16, r2=0):
        """Silinder bersumbu x."""
        def ring(x, q): return [np.array(at) + [x, q * np.sin(k * 2 * np.pi / n), q * np.cos(k * 2 * np.pi / n)] for k in range(n)]
        s.loft([ring(-w / 2, r2 or r * .001), ring(-w / 2, r), ring(w / 2, r), ring(w / 2, r2 or r * .001)], lambda i, j: m, True)
    def tube(s, path, r, m, n=7):
        path = np.array(path, float); rings = []
        for i, p in enumerate(path):
            t = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]; t /= np.linalg.norm(t); u = np.cross(t, [0, 1, 0] if abs(t[1]) < .9 else [1, 0, 0]); u /= np.linalg.norm(u); v = np.cross(t, u)
            q = r[i] if np.ndim(r) else r; rings.append([p + q * (np.cos(k * 2 * np.pi / n) * u + np.sin(k * 2 * np.pi / n) * v) for k in range(n)])
        s.loft(rings, lambda i, j: m, True, m)
    def wheel(s, x, z, r, w):
        s.disc((x, r, z), r, w, RUBBER, 18); o = np.sign(x) * (w / 2 + .004) if x else 0
        for q in ([o] if x else [-w / 2 - .003, w / 2 + .003]):
            s.disc((x + q, r, z), r * .64, .012, CHROME, 14); s.disc((x + q * 1.02 + np.sign(q) * .006, r, z), r * .2, .014, DARK, 8)
            for k in range(5): a = k * 2 * np.pi / 5; s.box((x + q + np.sign(q) * .004, r + np.sin(a) * r * .4, z + np.cos(a) * r * .4), (.014, .05, r * .16), DARK, -a)
def body(m, st, ring_mats):
    """st: (z, y bawah, y sabuk, lebar). Sisi agak cembung, tepi membulat."""
    rings = []
    for z, lo, hi, w in st:
        h = hi - lo; rings.append([np.array(p) for p in [(-w * .90, lo, z), (-w * .985, lo + h * .12, z), (-w, lo + h * .45, z), (-w * .985, lo + h * .78, z), (-w * .93, hi - h * .05, z), (-w * .80, hi, z), (0, hi + h * .03, z), (w * .80, hi, z), (w * .93, hi - h * .05, z), (w * .985, lo + h * .78, z), (w, lo + h * .45, z), (w * .985, lo + h * .12, z), (w * .90, lo, z)]])
    m.loft(rings, ring_mats, False, PAINT, True)
def cabin(m, st, glass):
    """st: (z bawah, z atap, y sabuk, y atap, lebar bawah, lebar atas); glass = pasangan segmen kaca."""
    rings = [[np.array(p) for p in [(-wb, yb, zb), (-(wb * .25 + wt * .75), yb + (yt - yb) * .80, zb + (zt - zb) * .80), (-wt * .93, yt - .015, zt), (-wt * .6, yt + .02, zt), (0, yt + .035, zt), (wt * .6, yt + .02, zt), (wt * .93, yt - .015, zt), (wb * .25 + wt * .75, yb + (yt - yb) * .80, zb + (zt - zb) * .80), (wb, yb, zb)]] for zb, zt, yb, yt, wb, wt in st]
    m.loft(rings, lambda i, j: GLASS if j in (0, 7) and i in glass else PAINT, flip=True)
    for r, s in ((rings[0], -1), (rings[-1], 1)):  # kaca belakang & depan
        c = np.mean(r, 0)
        a, b, c1, d = r[0], r[8], r[7], r[1]; q = [a, b, c1, d]
        inn = [np.mean(q, 0) + (p - np.mean(q, 0)) * [.90, .88, .88] + [0, 0, s * .012] for p in q]
        order = (lambda l: l if s > 0 else l[::-1])
        m.quad(*order([a, b, c1, d]), PAINT); m.quad(*order(inn), GLASS); m.quad(*order([r[1], r[7], r[6], r[2]]), PAINT); m.quad(*order([r[2], r[6], r[5], r[3]]), PAINT)
def lights(m, w, y, zf, zb, plate='x'):
    for s in (-1, 1): m.box((s * (w - .24), y, zf), (.36, .15, .08), WHITE); m.box((s * (w - .09), y + .12, zb), (.13, .34, .07), RED); m.box((s * (w - .10), y - .24, zf + .02), (.14, .08, .05), AMBER)
    m.box((0, y - .02, zf + .015), (w * .95, .12, .05), DARK); m.box((0, y - .26, zf + .03), (w * 1.5, .14, .05), DARK); m.box((0, y - .15, zf + .06), (.42, .12, .02), DARK); m.box((0, y - .05, zb - .02), (.42, .12, .03), DARK); m.box((0, y - .33, zb), (w * 1.9, .13, .10), DARK)
def mpv():
    m = M(); w = .83
    body(m, [(-2.08, .36, .98, w * .88), (-2.02, .26, 1.02, w * .97), (-1.2, .22, 1.02, w), (.6, .22, .98, w), (1.45, .22, .93, w * .98), (1.86, .26, .84, w * .92), (2.02, .34, .70, w * .82)], lambda i, j: DARK if j in (0, 11) else PAINT)
    cabin(m, [(-2.0, -1.86, 1.0, 1.60, .78, .66), (-1.92, -1.78, 1.0, 1.64, .79, .67), (-1.12, -1.1, 1.0, 1.70, .80, .68), (-1.04, -1.02, 1.0, 1.70, .80, .68), (-.18, -.18, .99, 1.70, .80, .68), (-.10, -.10, .99, 1.70, .80, .68), (.78, .42, .97, 1.67, .79, .67), (.90, .50, .96, 1.65, .78, .66), (1.28, .58, .93, 1.62, .76, .64)], (1, 3, 5, 7))
    lights(m, w, .72, 1.95, -2.07)
    for s in (-1, 1):
        for z in (-1.28, 1.24): m.disc((s * .775, .33, z), .39, .13, DARK, 18); m.wheel(s * .78, z, .31, .17)
        m.box((s * .92, 1.02, .82), (.16, .12, .08), PAINT); [m.box((s * .832, .84, z), (.02, .03, .15), CHROME) for z in (-.2, -1.0)]
    return m
def boxy(L, H, w, wheels, wins, front=.35, belt=1.05, wr=.30):
    """Angkot dan bus: badan kotak dengan jendela berderet."""
    m = M(); z0, z1 = -L / 2, L / 2
    body(m, [(z0, .34, belt, w * .94), (z0 + .08, .28, belt, w), (z1 - .5, .28, belt, w), (z1 - .08, .30, belt * .98, w * .97), (z1, .38, belt * .92, w * .9)], lambda i, j: DARK if j in (0, 11) else PAINT)
    st = [(z0 + .03, z0 + .14, belt - .01, H, w * .97, w * .90)]; glass = []; a = z0 + .22; step = (L - .22 - front - .35) / wins
    for k in range(wins): st += [(a, a, belt - .01, H, w * .97, w * .90), (a + step - .1, a + step - .1, belt - .01, H, w * .97, w * .90)]; glass.append(len(st) - 2); a += step
    st += [(z1 - .06, z1 - front, belt - .03, H - .03, w * .95, w * .88)]; cabin(m, st, glass); lights(m, w, .66, z1 + .0, z0 - .01)
    for s in (-1, 1):
        for z in wheels: m.disc((s * (w - .05), wr + .02, z), wr + .08, .13, DARK, 18); m.wheel(s * (w - .05), z, wr, .18)
        m.box((s * (w + .1), belt + .12, z1 - .35), (.14, .2, .07), DARK)
    return m
def pickup():
    m = M(); w = .82
    body(m, [(.35, .3, .98, w), (1.4, .28, .95, w), (1.95, .30, .84, w * .92), (2.1, .38, .72, w * .82)], lambda i, j: DARK if j in (0, 11) else PAINT)
    cabin(m, [(.38, .42, .96, 1.62, .77, .68), (.48, .5, .96, 1.65, .78, .69), (1.1, .9, .95, 1.64, .78, .68), (1.5, 1.0, .92, 1.60, .75, .66)], (1,)); lights(m, w, .70, 2.03, -2.2)
    m.box((0, .52, -.9), (1.0, .16, 2.6), DARK); m.box((0, .70, -.95), (1.66, .08, 2.5), PAINT)
    for s in (-1, 1): m.box((s * .81, .92, -.95), (.05, .40, 2.5), PAINT); [m.wheel(s * .76, z, .32, .18) for z in (-1.3, 1.35)]; m.box((s * .92, 1.04, 1.15), (.15, .12, .07), DARK)
    m.box((0, .92, -2.2), (1.66, .40, .05), PAINT); m.box((0, .92, .28), (1.66, .5, .05), PAINT)
    for k in range(6): m.disc((-.5 + (k % 3) * .5, .92 + .02 * (k % 2), -.5 - (k // 3) * .9), .20, .42, ((.86, .80, .62), 0), 9)
    return m
def scooter():
    m = M()
    for z in (-.62, .62): m.disc((0, .235, z), .235, .10, RUBBER, 18, .13); m.disc((0, .235, z), .13, .07, CHROME, 12)
    def sec(z, y0, y1, w): return [np.array(p) for p in [(-w, (y0 + y1) / 2, z), (-w * .8, y0 + (y1 - y0) * .85, z), (0, y1, z), (w * .8, y0 + (y1 - y0) * .85, z), (w, (y0 + y1) / 2, z), (w * .7, y0, z), (-w * .7, y0, z)]]
    m.loft([sec(-.92, .60, .70, .05), sec(-.78, .46, .74, .12), sec(-.45, .34, .74, .155), (sec(-.12, .30, .66, .14)), sec(.02, .24, .38, .13)], lambda i, j: PAINT, True, PAINT)
    m.loft([sec(.0, .22, .32, .14), sec(.34, .22, .32, .15)], lambda i, j: DARK, True, DARK)
    m.loft([sec(.30, .22, .40, .17), sec(.40, .34, .74, .19), sec(.46, .60, .96, .15), sec(.44, .80, 1.02, .10)], lambda i, j: PAINT, True, PAINT)
    m.loft([sec(-.84, .72, .79, .11), sec(-.6, .72, .82, .15), sec(-.2, .68, .79, .14), sec(.0, .66, .72, .09)], lambda i, j: DARK, True, DARK)
    m.loft([sec(.38, .42, .47, .055), sec(.62, .47, .53, .065), sec(.86, .36, .40, .05)], lambda i, j: PAINT, True, PAINT)
    m.tube([(0, .24, .63), (0, .62, .50), (0, 1.0, .40)], .03, DARK); m.tube([(-.34, 1.03, .30), (-.18, 1.05, .38), (0, 1.02, .42), (.18, 1.05, .38), (.34, 1.03, .30)], .018, DARK)
    m.box((0, .82, .555), (.17, .11, .05), WHITE, -.25); m.box((0, .62, -.925), (.16, .07, .03), RED); m.box((0, .47, -.93), (.2, .10, .01), DARK, .3)
    for s in (-1, 1): m.tube([(s * .2, 1.05, .37), (s * .27, 1.2, .36)], .007, DARK); m.box((s * .29, 1.23, .36), (.11, .07, .02), DARK)
    m.tube([(.15, .27, -.2), (.17, .27, -.5), (.17, .33, -.86)], [.03, .05, .045], CHROME); return m
def bicycle():
    m = M(); r = .33
    for z in (-.5, .55):
        ring = [(0, r + (r - .02) * np.sin(a), z + (r - .02) * np.cos(a)) for a in np.linspace(0, 2 * np.pi, 21)]; m.tube(ring, .018, RUBBER, 5)
        for k in range(8): a = k * np.pi / 8; m.box((0, r, z), (.005, .005, 2 * r - .06), CHROME, a)
    for a, b in [((0, .33, -.5), (0, .29, -.06)), ((0, .33, -.5), (0, .80, -.18)), ((0, .29, -.06), (0, .84, -.2)), ((0, .29, -.06), (0, .72, .40)), ((0, .78, -.18), (0, .82, .38)), ((0, .92, .36), (0, .33, .55))]: m.tube([a, b], .018, PAINT, 6)
    m.tube([(-.28, 1.0, .22), (-.1, 1.0, .38), (.1, 1.0, .38), (.28, 1.0, .22)], .014, DARK, 6); m.tube([(0, .92, .36), (0, 1.0, .38)], .014, CHROME, 6); m.box((0, .87, -.22), (.15, .06, .25), DARK); m.disc((.05, .29, -.06), .09, .012, CHROME, 12); m.box((0, .62, -.62), (.16, .02, .34), CHROME); m.box((.09, .24, -.06), (.09, .02, .06), DARK); m.box((-.09, .34, -.06), (.09, .02, .06), DARK); return m
parts = dict(car=mpv(), angkot=boxy(3.9, 1.86, .80, (-1.2, 1.2), 3), bus=boxy(9.2, 2.95, 1.22, (-2.8, 3.0), 7, .3, 1.25, .46), pickup=pickup(), motorcycle=scooter(), bicycle=bicycle())
blob, views, acc, meshes = b'', [], [], []
def add(a, comp, kind, t):
    global blob
    blob += b'\0' * (-len(blob) % 4); views.append(dict(buffer=0, byteOffset=len(blob), byteLength=a.nbytes, target=t)); blob += a.tobytes()
    acc.append(dict(bufferView=len(views) - 1, componentType=comp, count=a.size if kind == 'SCALAR' else len(a), type=kind, **(dict(min=a.min(0).tolist(), max=a.max(0).tolist()) if kind == 'VEC3' else {}))); return len(acc) - 1
for name, m in parts.items():
    T = np.array(m.t); n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); area = np.linalg.norm(n, axis=1); ok = area > 1e-9; T, n = T[ok], n[ok]; mats = [q for q, k in zip(m.c, ok) if k]
    unit = n / np.linalg.norm(n, axis=1, keepdims=True); key = {}; out = {}; V = []; idx = []
    for i, t in enumerate(T):
        for p in t: key.setdefault(tuple(np.round(p, 4)), []).append(i)
    for i, t in enumerate(T):
        for p in t:
            q = [j for j in key[tuple(np.round(p, 4))] if unit[j] @ unit[i] > .76]; s = n[q].sum(0); s /= np.linalg.norm(s) + 1e-9
            k = (*np.round(p, 4), *np.round(s, 2), *mats[i][0], mats[i][1])
            if k not in out: out[k] = len(V); V.append((*p, *s, *mats[i][0], mats[i][1]))
            idx.append(out[k])
    V = np.array(V, '<f4'); c = np.concatenate([V[:, 6:9], np.ones((len(V), 1))], 1).astype('<f4'); u2 = np.stack([np.full(len(V), -1), V[:, 9]], 1).astype('<f4')
    at = dict(POSITION=add(V[:, :3], 5126, 'VEC3', 34962), NORMAL=add(V[:, 3:6], 5126, 'VEC3', 34962), COLOR_0=add(c, 5126, 'VEC4', 34962), TEXCOORD_0=add(V[:, [0, 2]], 5126, 'VEC2', 34962), TEXCOORD_1=add(u2, 5126, 'VEC2', 34962))
    meshes.append(dict(name=name, primitives=[dict(attributes=at, indices=add(np.array(idx, '<u4'), 5125, 'SCALAR', 34963))])); print(name, len(idx) // 3)
g = dict(asset=dict(version='2.0'), scene=0, scenes=[dict(nodes=list(range(len(meshes))))], nodes=[dict(name=q['name'], mesh=i) for i, q in enumerate(meshes)], meshes=meshes, accessors=acc, bufferViews=views, buffers=[dict(byteLength=len(blob) + (-len(blob) % 4))])
j = json.dumps(g).encode(); j += b' ' * (-len(j) % 4); blob += b'\0' * (-len(blob) % 4)
open(OUT, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(j) + len(blob)) + struct.pack('<II', len(j), 0x4E4F534A) + j + struct.pack('<II', len(blob), 0x004E4942) + blob)
