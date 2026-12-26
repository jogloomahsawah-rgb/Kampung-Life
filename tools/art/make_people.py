"""Membuat assets/people/{male,female}.glb dan kulit.png dari data CC0 MakeHuman.
Pakai: python make_people.py <folder makehuman/data>   (butuh bpy, numpy, scipy, pillow)
Setiap bagian (kepala, baju, rambut, ...) jadi mesh sendiri; game menggabungkannya sesuai penampilan."""
import sys, os, json, struct, re
import numpy as np
import bpy
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial import cKDTree
DATA = sys.argv[1]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/people/')

V, UV, faces, group = [], [], {}, ''
for line in open(DATA + '/3dobjs/base.obj'):
    t = line.split()
    if not t: continue
    if t[0] == 'v': V.append([float(x) for x in t[1:4]])
    elif t[0] == 'vt': UV.append([float(x) for x in t[1:3]])
    elif t[0] == 'g': group = t[1]
    elif t[0] == 'f':
        faces.setdefault(group, []).append([[int(a) - 1 for a in p.split('/')[:2]] for p in t[1:]])
V, UV = np.array(V), np.array(UV)

def target(name):
    d = np.zeros_like(V)
    for line in open(f'{DATA}/targets/{name}.target'):
        if line[0] != '#' and line.strip():
            i, x, y, z = line.split(); d[int(i)] = float(x), float(y), float(z)
    return d

BONES = [('hips', None), ('spine', 'hips'), ('chest', 'spine'), ('neck', 'chest'), ('head', 'neck')]
for s in 'LR':
    BONES += [('clav.' + s, 'chest'), ('arm.' + s, 'clav.' + s), ('fore.' + s, 'arm.' + s), ('hand.' + s, 'fore.' + s), ('fingers.' + s, 'hand.' + s),
              ('thigh.' + s, 'hips'), ('shin.' + s, 'thigh.' + s), ('foot.' + s, 'shin.' + s)]
NAMES = [b[0] for b in BONES]; IDX = {n: i for i, n in enumerate(NAMES)}; PARENT = [IDX[b[1]] if b[1] else -1 for b in BONES]
JOINT = {'hips': 'root', 'spine': 'spine04', 'chest': 'spine02', 'neck': 'neck01', 'head': 'head', 'clav': 'clavicle', 'arm': 'upperarm01', 'fore': 'lowerarm01',
         'hand': 'wrist', 'fingers': 'finger3-1', 'thigh': 'upperleg01', 'shin': 'lowerleg01', 'foot': 'foot'}

def simple(b):
    s = b[-2:] if b[-2:] in ('.L', '.R') else ''
    for keys, to in [(('spine05', 'spine04'), 'spine'), (('spine', 'breast'), 'chest'), (('neck',), 'neck'), (('root', 'pelvis'), 'hips'),
                     (('clavicle', 'shoulder'), 'clav' + s), (('upperarm',), 'arm' + s), (('lowerarm',), 'fore' + s), (('wrist', 'metacarpal', 'finger1'), 'hand' + s),
                     (('finger',), 'fingers' + s), (('upperleg',), 'thigh' + s), (('lowerleg',), 'shin' + s), (('foot', 'toe'), 'foot' + s)]:
        if b.startswith(keys): return to
    return 'head'

skel = json.load(open(DATA + '/rigs/default.mhskel')); raw = json.load(open(DATA + '/rigs/default_weights.mhw'))['weights']
W = np.zeros((len(V), len(NAMES))); LIPS = np.zeros(len(V)); LIDS = np.zeros(len(V))
for b, list_ in raw.items():
    a = np.array(list_)
    if not len(a): continue
    np.add.at(W[:, IDX[simple(b)]], a[:, 0].astype(int), a[:, 1])
    if b.startswith('oris'): np.add.at(LIPS, a[:, 0].astype(int), a[:, 1])
    if b.startswith('orbicularis'): np.add.at(LIDS, a[:, 0].astype(int), a[:, 1])

body_ids = np.unique([c[0] for f in faces['body'] for c in f])
def fill_weights(P):
    """Titik pembantu tanpa bobot memakai bobot kulit terdekat."""
    miss = np.where(W.sum(1) < .01)[0]
    ok = body_ids[W[body_ids].sum(1) > .01]
    d, n = cKDTree(P[ok]).query(P[miss], k=4)
    w = 1 / (d + 1e-4); W[miss] = (W[ok[n]] * w[..., None]).sum(1) / w.sum(1)[:, None]
    W[:] = W / W.sum(1, keepdims=True)

def grow(P, F, amount):
    n = np.zeros_like(P); f = np.array(F)
    a = np.cross(P[f[:, 1]] - P[f[:, 0]], P[f[:, 2]] - P[f[:, 0]])
    for k in range(f.shape[1]): np.add.at(n, f[:, k], a)
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    return P + n * (amount[:, None] if np.ndim(amount) else amount), n

def smooth(P, F, times, mask=None):
    f = np.array(F); e = np.concatenate([f[:, [k, (k + 1) % f.shape[1]]] for k in range(f.shape[1])]); e = np.unique(np.sort(e, 1), axis=0)
    for _ in range(times):
        s = np.zeros_like(P); c = np.zeros(len(P))
        for a, b in ((0, 1), (1, 0)): np.add.at(s, e[:, a], P[e[:, b]]); np.add.at(c, e[:, a], 1)
        q = np.where(c[:, None] > 0, s / np.maximum(c, 1)[:, None], P)
        P = P + (q - P) * (.6 if mask is None else .6 * mask[:, None])
    return P

def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def decimate(P, uv, F, FU, w, shade, tris):
    """Lewat Blender: grup titik, uv, dan warna ikut diinterpolasi."""
    used = np.unique(np.array([i for f in F for i in f])); m = -np.ones(len(P), int); m[used] = range(len(used))
    me = bpy.data.meshes.new('m'); me.from_pydata(P[used].tolist(), [], [[int(m[i]) for i in f] for f in F]); ob = bpy.data.objects.new('o', me)
    bpy.context.scene.collection.objects.link(ob)
    layer = me.uv_layers.new(name='u'); flat = [uv[i] for f in FU for i in f]; layer.data.foreach_set('uv', np.array(flat, 'f').ravel())
    col = me.attributes.new('shade', 'FLOAT', 'POINT'); col.data.foreach_set('value', shade[used].astype('f'))
    for j, n in enumerate(NAMES):
        g = ob.vertex_groups.new(name=n)
        for k, x in enumerate(w[used, j]):
            if x > .004: g.add([k], float(x), 'REPLACE')
    count = sum(len(f) - 2 for f in F)
    if count > tris:
        mod = ob.modifiers.new('d', 'DECIMATE'); mod.ratio = tris / count
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); o = ev.to_mesh(); o.calc_loop_triangles()
    co = np.empty(len(o.vertices) * 3, 'f'); o.vertices.foreach_get('co', co); co = co.reshape(-1, 3)
    no = np.empty(len(o.vertices) * 3, 'f'); o.vertices.foreach_get('normal', no); no = no.reshape(-1, 3)
    loops = np.array([t.loops for t in o.loop_triangles]).ravel(); vi = np.empty(len(o.loops), 'i'); o.loops.foreach_get('vertex_index', vi)
    u = np.empty(len(o.loops) * 2, 'f'); o.uv_layers[0].data.foreach_get('uv', u); u = u.reshape(-1, 2)
    sh = np.empty(len(o.vertices), 'f'); o.attributes['shade'].data.foreach_get('value', sh)
    ww = np.zeros((len(co), len(NAMES)), 'f')
    for i, v in enumerate(o.vertices):
        for g in v.groups: ww[i, g.group] = g.weight
    key = np.concatenate([vi[loops][:, None], np.round(u[loops] * 4096)], 1).astype(int)
    uq, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    v = uq[:, 0]; out = dict(pos=co[v], nor=no[v], uv=u[loops[first]], shade=sh[v], w=ww[v], tri=inv.reshape(-1, 3))
    bpy.data.objects.remove(ob); return out

def person(gender):
    global W0
    P = V + target(f'macrodetails/asian-{gender}-young') + target(f'macrodetails/universal-{gender}-young-averagemuscle-averageweight')
    fill_weights(P)
    P[:, 1] -= P[body_ids, 1].min(); tall = P[body_ids, 1].max()
    scale = (1.70 if gender == 'male' else 1.60) / tall; P *= scale
    def joint(name): return P[skel['joints'][skel['bones'][name]['head']]].mean(0)
    J = np.array([joint(JOINT[n.split('.')[0]] + ('.' + n.split('.')[1] if '.' in n else '')) for n in NAMES])
    J[:3, 0] = J[3:5, 0] = 0
    tights = [[c[0] for c in f] for f in faces['helper-tights']]; tu = [[c[1] for c in f] for f in faces['helper-tights']]
    body = [[c[0] for c in f] for f in faces['body']]; bu = [[c[1] for c in f] for f in faces['body']]
    top = np.argmax(W, 1); y = P[:, 1]
    along = np.zeros(len(P))  # 0 di bahu .. 1 di siku .. 2 di pergelangan
    for s in 'LR':
        a, b, c = J[IDX['arm.' + s]], J[IDX['fore.' + s]], J[IDX['hand.' + s]]
        side = P[:, 0] * np.sign(a[0]) > 0
        t1 = ((P - a) @ (b - a)) / ((b - a) @ (b - a)); t2 = 1 + ((P - b) @ (c - b)) / ((c - b) @ (c - b))
        arm = np.isin(top, [IDX[k + s] for k in ('arm.', 'fore.', 'hand.', 'fingers.')])
        along = np.where(side & arm, np.where(t1 < 1, t1, np.maximum(t2, 1)), along)
    hipy, neck, kneey = J[0][1], J[3], J[IDX['shin.L']][1]
    torso = np.isin(top, [IDX[k] for k in ('hips', 'spine', 'chest', 'neck', 'clav.L', 'clav.R', 'arm.L', 'arm.R', 'fore.L', 'fore.R', 'thigh.L', 'thigh.R')])
    def pick(F, FU, ok): r = [(f, u) for f, u in zip(F, FU) if all(ok[i] for i in f)]; return [a for a, _ in r], [b for _, b in r]
    parts = {}
    one = np.ones(len(P))
    # Kulit: kepala dan leher, lengan bawah + tangan, kaki bawah (untuk sandal/rok).
    neckline = neck[1] - .02
    f, u = pick(body, bu, np.isin(top, [IDX['head'], IDX['neck']]) | (np.isin(top, [IDX[k] for k in ('chest', 'clav.L', 'clav.R')]) & (y > neckline - .05) & (np.hypot(P[:, 0], P[:, 2] - neck[2]) < .095)))
    parts['head'] = decimate(P, UV, f, u, W, one, 1700)
    f, u = pick(body, bu, along > .35); parts['arms'] = decimate(P, UV, f, u, W, one, 760)
    for s in 'lr':
        ef = [[c[0] for c in f] for f in faces[f'helper-{s}-eye']]; eu = [[c[1] for c in f] for f in faces[f'helper-{s}-eye']]
        ids = np.unique(np.array(ef)); c = P[ids].mean(0); r = np.abs(P[ids] - c).max()
        d = P - c; ang = np.hypot(d[:, 0], d[:, 1]) / r
        sh = np.where(d[:, 2] > 0, np.where(ang < .22, .03, np.where(ang < .52, .16, .95)), .95)
        w = np.zeros_like(W); w[:, IDX['head']] = 1
        # Sebar warna iris per titik: jala mata cukup rapat setelah dibagi dua kali.
        parts['eye_' + s] = eyeball(c, r)
    # Baju: kain longgar dari jala pembantu, lipatan otot dihaluskan.
    TP = smooth(P, tights, 3)
    fem = gender == 'female'
    def shirt(limit, loose, hem):
        ok = torso & (along < limit) & (y > hem) & (y < neck[1] + .012)
        ok &= ~(np.isin(top, [IDX['thigh.L'], IDX['thigh.R']]) & (y < hem))
        F, FU = pick(tights, tu, ok)
        waist = ss(hipy - .1, hipy + .25, y)
        amt = loose * (1.0 + .5 * (1 - waist)) + .010 * ss(.3, limit, along)
        Q, _ = grow(smooth(TP, F, 5), F, amt)
        # Hem jatuh lurus dari dada.
        low = 1 - ss(hipy - .05, hipy + .22, y); mid = along == 0
        Q[:, 0] = np.where(mid, Q[:, 0] * (1 + low * .04), Q[:, 0])
        fold = np.sin(P[:, 1] * 46 + np.sin(P[:, 0] * 19) * 2.2) * .0028 * ss(.25, -.05, np.abs(y - hipy - .1)) + np.sin(along * 21 + P[:, 2] * 40) * .0022 * (along > .5)
        Q += (Q - TP) / (np.linalg.norm(Q - TP, axis=1, keepdims=True) + 1e-6) * fold[:, None]
        sh = .93 + fold * 38 - .14 * ss(.0, -.09, y - hem - .06) * 0
        sh = np.where(np.abs(along - limit) < .06, sh * .8, sh)
        return Q, F, FU, sh
    for name, limit, loose, tris in (('tee', .72, .013, 760), ('long', 2.0, .015, 1100)):
        Q, F, FU, sh = shirt(limit, loose, hipy - .075); parts[name] = decimate(Q, UV, F, FU, W, sh, tris)
    # Celana dan rok.
    legs = np.isin(top, [IDX[k] for k in ('hips', 'spine', 'thigh.L', 'thigh.R', 'shin.L', 'shin.R', 'foot.L', 'foot.R')])
    for name, low, tris in (('pants', .040, 760), ('shorts', kneey - .03, 420)):
        F, FU = pick(tights, tu, legs & (y > low) & (y < hipy + .10))
        amt = .010 + .020 * ss(hipy - .05, kneey, y) + .012 * ss(kneey, .06, y)
        Q, _ = grow(smooth(TP, F, 8, ss(hipy + .1, hipy - .12, y) * .8 + .2), F, amt)
        fold = np.sin(y * 60 + P[:, 0] * 30) * .003 * (np.exp(-((y - kneey) / .07) ** 2) + np.exp(-((y - .1) / .06) ** 2) * 1.3)
        Q, _ = grow(Q, F, fold); parts[name] = decimate(Q, UV, F, FU, W, .9 + fold * 40, tris)
    sk = [[c[0] for c in f] for f in faces['helper-skirt']]; su = [[c[1] for c in f] for f in faces['helper-skirt']]
    Q, _ = grow(smooth(P, sk, 2), sk, .012)
    ang = np.arctan2(P[:, 0], P[:, 2]); fold = np.cos(ang * 13) * .012 * ss(hipy, .2, y); Q, _ = grow(Q, sk, fold)
    ws = W.copy(); low = ss(hipy, kneey, y); side = ss(-.10, .10, P[:, 0])
    ws[:] = 0; ws[:, IDX['hips']] = 1 - low * .8
    for s, k in (('L', side if J[IDX['thigh.L']][0] > 0 else 1 - side), ('R', 1 - side if J[IDX['thigh.L']][0] > 0 else side)): ws[:, IDX['thigh.' + s]] = low * .8 * k
    parts['skirt'] = decimate(Q, UV, sk, su, ws, .9 + fold * 9, 520)
    # Sepatu: ujung kaki dari jala pembantu, telapak diratakan.
    F, FU = pick(tights, tu, legs & (y < .16)); Q, _ = grow(smooth(TP, F, 6), F, .011)
    Q[:, 1] = np.where(Q[:, 1] < .03, np.minimum(Q[:, 1], .0), Q[:, 1]); parts['shoes'] = decimate(Q, UV, F, FU, W, np.where(y < .028, 3.0, .9), 360)
    # Rambut pendek dari kulit kepala; rambut panjang dan kerudung dari jala rambut.
    crown = P[body_ids, 1].max(); H = J[IDX['head']].copy(); H[1] = crown - .135 * crown  # dagu
    face_z = P[body_ids][(y[body_ids] > H[1])][:, 2].max(); size = crown - H[1]
    rel = (P - [0, H[1], H[2]]) / size  # ketinggian relatif terhadap tengkorak
    hairline = .70 - .42 * ss(.42, .02, rel[:, 2]) - .30 * ss(.0, -.35, rel[:, 2]) + .06 * np.cos(rel[:, 0] * 16) * (rel[:, 2] > .3)
    scalp = (top == IDX['head']) & (rel[:, 1] > hairline)
    ears = (np.abs(rel[:, 0]) > .335) & (rel[:, 1] < .50) & (rel[:, 2] > -.22); scalp &= ~ears
    F, FU = pick(body, bu, scalp); edge = rel[:, 1] - hairline
    strand = np.sin(np.arctan2(P[:, 0], P[:, 2] - H[2]) * 38 + rel[:, 1] * 5) + .6 * np.sin(np.arctan2(P[:, 0], P[:, 2] - H[2]) * 83 + 1)
    base = smooth(P, F, 3); full = ss(0, .22, edge)
    for name, vol, extra in (('hair_short', .020, 0), ('hair_quiff', .022, .035), ('hair_curly', .034, 0)):
        amt = .003 + vol * full + strand * .0016 * full + extra * full * ss(.0, .45, rel[:, 2]) * ss(.6, .95, rel[:, 1])
        if name == 'hair_curly':
            rr = np.random.default_rng(3); amt = amt + (np.sin(P[:, 0] * 170) * np.sin(P[:, 1] * 160 + 1) * np.sin(P[:, 2] * 165 + 2)) * .012 * full
        Q, _ = grow(base, F, amt); parts[name] = decimate(Q, UV, F, FU, W, .85 + strand * .11 + full * .1, 1100)
    hf = [[c[0] for c in f] for f in faces['helper-hair']]; hu = [[c[1] for c in f] for f in faces['helper-hair']]
    side_ = ~((rel[:, 2] > .10) & (rel[:, 1] < .74)); hf, hu = pick(hf, hu, side_)  # wajah tetap terbuka
    wh = np.zeros_like(W); down = ss(H[1] - .02, H[1] - .16, y); wh[:, IDX['head']] = 1 - down * .75; wh[:, IDX['chest']] = down * .75
    ids = np.unique(np.array([i for f in hf for i in f])); print(gender, 'jala rambut', P[ids].min(0).round(2), P[ids].max(0).round(2), 'kepala', H.round(2), crown.round(2), face_z.round(2))
    Q, _ = grow(P, hf, -.004 + strand * .002); parts['hair_long'] = decimate(Q, UV, hf, hu, wh, .85 + strand * .12, 1300)
    parts['hijab'] = hijab(P, body, bu, top, H, neck, J, rel, size)
    # Pose dasar baru: lengan turun di samping badan supaya animasi cukup memutar sumbu x.
    M = [np.eye(4) for _ in NAMES]
    def rot(axis, a): c, s_ = np.cos(a), np.sin(a); R = np.eye(4); i, j = [(1, 2), (2, 0), (0, 1)][axis]; R[i, i] = c; R[j, j] = c; R[i, j] = -s_; R[j, i] = s_; return R
    def about(R, p): T = np.eye(4); T[:3, 3] = p; U = np.eye(4); U[:3, 3] = -p; return T @ R @ U
    for s in 'LR':
        a, b, c = (J[IDX[k + s]] for k in ('arm.', 'fore.', 'hand.')); sg = np.sign(a[0]); d = b - a
        out = np.arctan2(abs(d[0]), -d[1]); R1 = about(rot(2, -sg * (out - .13)), a)
        d1 = R1[:3, :3] @ d; R1 = about(rot(0, np.arctan2(d1[2], -d1[1])), a) @ R1
        b1, c1 = (R1 @ [*b, 1])[:3], (R1 @ [*c, 1])[:3]; d2 = c1 - b1
        R2 = about(rot(2, -sg * (np.arctan2(sg * d2[0], -d2[1]) - .06)), b1); d3 = R2[:3, :3] @ d2; R2 = about(rot(0, np.arctan2(d3[2], -d3[1]) - .16), b1) @ R2 @ R1
        for k in ('arm.', ): M[IDX[k + s]] = R1
        for k in ('fore.', 'hand.', 'fingers.'): M[IDX[k + s]] = R2
        half = np.eye(4); M[IDX['clav.' + s]] = half
    M = np.array(M)
    NJ = np.array([(M[i if NAMES[i][:4] not in ('fore',) else IDX['arm' + NAMES[i][4:]]] @ [*J[i], 1])[:3] for i in range(len(J))])
    for p in parts.values():
        if p.get('posed'): continue
        w = p['w']; top4 = np.argsort(-w, 1)[:, :4]; ww = np.take_along_axis(w, top4, 1); ww /= ww.sum(1, keepdims=True)
        T = (M[top4] * ww[..., None, None]).sum(1)
        p['pos'] = np.einsum('nij,nj->ni', T[:, :3, :3], p['pos']) + T[:, :3, 3]; n = np.einsum('nij,nj->ni', T[:, :3, :3], p['nor'])
        p['nor'] = n / np.linalg.norm(n, axis=1, keepdims=True); p['b'], p['bw'] = top4, ww
    write(gender, parts, NJ)
    if gender == 'male': paint(P, body, bu, H, size, J)
    print(gender, {k: len(p['tri']) for k, p in parts.items()})

def eyeball(c, r):
    pos, nor, sh, tri = [], [], [], []
    rings = [0, .2, .21, .47, .5, .56, .9, 1.5]
    tone = [.02, .02, .22, .13, .10, .92, .95, .85]; n = 10
    for a, t in zip(rings, tone):
        for k in range(n):
            q = k * 2 * np.pi / n; d = np.array([np.sin(a) * np.cos(q), np.sin(a) * np.sin(q), np.cos(a)]); pos.append(c + d * r * .985); nor.append(d); sh.append(t)
    for i in range(len(rings) - 1):
        for k in range(n):
            a, b, e, f = i * n + k, i * n + (k + 1) % n, (i + 1) * n + k, (i + 1) * n + (k + 1) % n; tri += [[a, e, b], [b, e, f]]
    w = np.zeros((len(pos), len(NAMES))); w[:, IDX['head']] = 1
    return dict(pos=np.array(pos), nor=np.array(nor), uv=np.zeros((len(pos), 2)), shade=np.array(sh), w=w, tri=np.array(tri))

def hijab(P, body, bu, top, H, neck, J, rel, size):
    """Kerudung: selubung bola di kepala yang turun ke bahu, wajah terbuka."""
    n, rings = 26, 16; pos, sh, w = [], [], []
    c = np.array([0, H[1] + size * .50, H[2] - .004]); ids = body_ids; hx = np.abs(P[ids][(top[ids] == IDX['head']) & (rel[ids, 1] > .55), 0]).max(); hz = (P[ids][top[ids] == IDX['head']][:, 2].max() - P[ids][top[ids] == IDX['head']][:, 2].min()) / 2
    shoulder = abs(J[IDX['arm.L']][0])
    for i in range(rings):
        t = i / (rings - 1)
        for k in range(n + 1):
            q = (k / n - .5) * 2 * np.pi; front = np.cos(q)  # q=0 depan
            if t < .52:   # kepala
                a = t / .52 * np.pi * .60; rx, rz = hx + .020, hz * .97 + .012; p = c + [np.sin(a) * np.sin(q) * rx, np.cos(a) * size * .56, np.sin(a) * front * rz]
            else:         # leher lalu jatuh ke dada
                u = (t - .52) / .48; a = np.pi * .60; y0 = c[1] + np.cos(a) * size * .56; y1 = neck[1] - (.17 if front > 0 else .13) - .04 * front
                r = u * u * (3 - 2 * u); rx = (hx + .020) * np.sin(a) * (1 - r) + (shoulder * .92) * r; rz = (hz + .010) * np.sin(a) * (1 - r) + (.155 + .02 * front) * r
                p = np.array([np.sin(q) * rx, y0 + (y1 - y0) * u, c[2] * (1 - r) + (neck[2] + .025) * r + front * rz])
                p += np.array([np.sin(q), 0, front]) * np.sin(q * 9 + u * 5) * .006 * u
            pos.append(p); sh.append(.9 + .1 * np.sin(q * 9 + t * 9) * (t > .5)); a4 = np.zeros(len(NAMES)); m = ss(.60, .85, t); a4[IDX['head']] = 1 - m; a4[IDX['chest']] = m; w.append(a4)
    pos = np.array(pos); tri = []
    def open_face(i): d = pos[i] - c; return d[2] > 0 and (d[0] / (hx * .86)) ** 2 + ((d[1] + size * .10) / (size * .47)) ** 2 < 1
    for i in range(rings - 1):
        for k in range(n):
            a, b = i * (n + 1) + k, i * (n + 1) + k + 1; e, f = a + n + 1, b + n + 1
            if sum(open_face(x) for x in (a, b, e, f)) < 3: tri += [[a, e, b], [b, e, f]]
    tri = np.array(tri); nor = np.zeros_like(pos); fn = np.cross(pos[tri[:, 1]] - pos[tri[:, 0]], pos[tri[:, 2]] - pos[tri[:, 0]])
    for k in range(3): np.add.at(nor, tri[:, k], fn)
    nor /= np.linalg.norm(nor, axis=1, keepdims=True) + 1e-9
    return dict(pos=pos, nor=nor, uv=np.zeros((len(pos), 2)), shade=np.array(sh), w=np.array(w), tri=tri)

def paint(P, body, bu, H, size, J):
    """Warna kulit di ruang UV: bibir, alis, rona, pangkal rambut, dan bayangan lekuk."""
    N = 1024; pos = np.zeros((N, N, 3), 'f'); lip = np.zeros((N, N), 'f'); done = np.zeros((N, N), bool); headmask = np.zeros((N, N), 'f')
    hw = W[:, IDX['head']]
    for f, u in zip(body, bu):
        for k in range(1, len(f) - 1):
            i = [f[0], f[k], f[k + 1]]; t = UV[[u[0], u[k], u[k + 1]]] * [N, -N] + [0, N]
            x0, y0 = np.floor(t.min(0)).astype(int) - 1; x1, y1 = np.ceil(t.max(0)).astype(int) + 1
            gx, gy = np.meshgrid(np.arange(max(x0, 0), min(x1, N)), np.arange(max(y0, 0), min(y1, N)))
            d = (t[1, 0] - t[0, 0]) * (t[2, 1] - t[0, 1]) - (t[2, 0] - t[0, 0]) * (t[1, 1] - t[0, 1])
            if abs(d) < 1e-9: continue
            b = ((gx + .5 - t[0, 0]) * (t[2, 1] - t[0, 1]) - (t[2, 0] - t[0, 0]) * (gy + .5 - t[0, 1])) / d
            c = ((t[1, 0] - t[0, 0]) * (gy + .5 - t[0, 1]) - (gx + .5 - t[0, 0]) * (t[1, 1] - t[0, 1])) / d
            e = .25; ok = (b >= -e) & (c >= -e) & (b + c <= 1 + e) & ~done[gy, gx] if False else (b >= -.05) & (c >= -.05) & (b + c <= 1.05)
            w = np.stack([1 - b - c, b, c], -1)[ok]; pos[gy[ok], gx[ok]] = w @ P[i]; lip[gy[ok], gx[ok]] = w @ LIPS[i]; headmask[gy[ok], gx[ok]] = w @ hw[i]; done[gy[ok], gx[ok]] = True
    eyes = [P[np.unique([c[0] for f in faces[f'helper-{s}-eye'] for c in f])].mean(0) for s in 'lr']; e = np.array([abs(eyes[0][0]), eyes[0][1], eyes[0][2]])
    rgb = np.ones((N, N, 3), 'f'); X, Y, Z = np.abs(pos[..., 0]), pos[..., 1], pos[..., 2]; face = (headmask > .5) & (Z > H[2] + .02)
    r = np.random.default_rng(2); fine = nd.gaussian_filter(r.normal(size=(N, N)), 1.2); fine /= fine.std(); broad = nd.gaussian_filter(r.normal(size=(N, N)), 14); broad /= broad.std()
    rgb *= (1 + fine * .018 + broad * .022)[..., None]
    red = np.exp(-(((X - .042) / .028) ** 2 + ((Y - e[1] + .038) / .026) ** 2)) + np.exp(-((X / .016) ** 2 + ((Y - e[1] + .042) / .018) ** 2)); rgb *= 1 - (red * face)[..., None] * [.0, .09, .10]
    # Mulut: titik bibir dari bobot, dibatasi elips.
    lipv = P[LIPS > .6]; my = np.median(lipv[:, 1]) if len(lipv) else e[1] - .072
    print('mata', e.round(3), 'mulut', round(float(my), 3))
    m = ss(1.12, .82, np.hypot(X / .0265, (Y - my) / (.0095 * (1.15 - .5 * np.clip(X / .0265, 0, 1))))) * face; rgb *= 1 - m[..., None] * [.24, .44, .40]
    line = np.exp(-((Y - my) / .0012) ** 2) * (X < .026) * face; rgb *= 1 - line[..., None] * .55
    # Alis melengkung di atas mata.
    t = (X - (e[0] - .021)) / .046; arch = e[1] + .0205 + .0065 * np.sin(np.clip(t, 0, 1) * 2.3); th = .0044 * (1.1 - .75 * np.clip(t, 0, 1))
    hair = ss(1.25, .5, np.abs(Y - arch) / th) * ss(-.05, .10, t) * ss(1.05, .85, t) * face * np.clip(.86 + fine * .16, 0, 1); rgb *= 1 - hair[..., None] * [.74, .80, .84]
    lash = np.exp(-((np.hypot((X - e[0]) / 1.55, (Y - e[1]) * 1.15) - .0098) / .0017) ** 2) * (Y > e[1] - .003) * face; rgb *= 1 - lash[..., None] * .62
    sock = np.exp(-(((X - e[0]) / .020) ** 2 + ((Y - e[1]) / .014) ** 2)) * face; rgb *= 1 - sock[..., None] * [.10, .16, .15]
    under = ss(H[1] + size * .02, H[1] - .05, Y) * (Z < H[2] + .09); rgb *= 1 - (under * .22)[..., None]
    miss = ~done; ii = nd.distance_transform_edt(miss, return_distances=False, return_indices=True); rgb = rgb[ii[0], ii[1]]
    Image.fromarray((np.clip(rgb, 0, 1.15) / 1.15 * 255).astype('uint8')).save(OUT + 'kulit.png')

def write(name, parts, J):
    blob, views, acc, meshes, nodes = b'', [], [], [], []
    def add(a, comp, kind, target=None, mm=False):
        nonlocal blob
        while len(blob) % 4: blob += b'\0'
        views.append(dict(buffer=0, byteOffset=len(blob), byteLength=a.nbytes, **({'target': target} if target else {}))); blob += a.tobytes()
        acc.append(dict(bufferView=len(views) - 1, componentType=comp, count=len(a) if kind != 'SCALAR' else a.size, type=kind, **(dict(min=a.min(0).tolist(), max=a.max(0).tolist()) if mm else {}))); return len(acc) - 1
    for k, p in parts.items():
        col = np.repeat((np.clip(p['shade'] * .33, 0, 1) * 255).astype('uint8')[:, None], 4, 1); col[:, 3] = 255
        at = dict(POSITION=add(p['pos'].astype('<f4'), 5126, 'VEC3', 34962, True), NORMAL=add(p['nor'].astype('<f4'), 5126, 'VEC3', 34962),
                  TEXCOORD_0=add((p['uv'] * [1, -1] + [0, 1]).astype('<f4'), 5126, 'VEC2', 34962), COLOR_0=add(col, 5121, 'VEC4', 34962),
                  JOINTS_0=add(p['b'].astype('u1'), 5121, 'VEC4', 34962), WEIGHTS_0=add(p['bw'].astype('<f4'), 5126, 'VEC4', 34962)); acc[at['COLOR_0']]['normalized'] = True
        meshes.append(dict(name=k, primitives=[dict(attributes=at, indices=add(p['tri'].astype('<u2').ravel(), 5123, 'SCALAR', 34963))]))
    for i, n in enumerate(NAMES):
        t = J[i] - (J[PARENT[i]] if PARENT[i] >= 0 else 0); nodes.append(dict(name=n.replace('.', '_'), translation=[float(x) for x in t], children=[j for j, q in enumerate(PARENT) if q == i]))
        if not nodes[-1]['children']: del nodes[-1]['children']
    ib = np.array([np.block([[np.eye(3), -J[i][:, None]], [np.zeros((1, 3)), np.ones((1, 1))]]).T for i in range(len(J))], '<f4').reshape(-1, 16); inv = add(ib, 5126, 'MAT4')
    first = len(nodes)
    for i, m in enumerate(meshes): nodes.append(dict(name=m['name'], mesh=i, skin=0))
    g = dict(asset=dict(version='2.0', copyright='CC0, dari MakeHuman'), scene=0, scenes=[dict(nodes=[0] + list(range(first, len(nodes))))], nodes=nodes, meshes=meshes, accessors=acc, bufferViews=views,
             skins=[dict(joints=list(range(len(NAMES))), inverseBindMatrices=inv, skeleton=0)], buffers=[dict(byteLength=len(blob))])
    j = json.dumps(g, separators=(',', ':')).encode(); j += b' ' * (-len(j) % 4); blob += b'\0' * (-len(blob) % 4)
    open(OUT + name + '.glb', 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(j) + len(blob)) + struct.pack('<II', len(j), 0x4E4F534A) + j + struct.pack('<II', len(blob), 0x004E4942) + blob)

BASEW = W.copy()
for g in ('male', 'female'): W[:] = BASEW; person(g)
