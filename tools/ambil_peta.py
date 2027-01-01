#!/usr/bin/env python3
"""Mengambil jalan, sungai, dan alun-alun nyata di sepuluh kota dan menulis tools/peta/<id>.json untuk tools/rancang_kota.py.
   python3 tools/ambil_peta.py unduh    # sekali, beberapa menit; hasil mentah di build/peta
   python3 tools/ambil_peta.py [id ...]
Sumber: Overture Maps Foundation (data terbuka di Amazon S3) yang memuat data © OpenStreetMap contributors.
Lisensi: Open Database License (ODbL) 1.0, https://www.openstreetmap.org/copyright. Hasilnya, termasuk tools/peta
dan jalan serta sungai di data/kota, memakai lisensi yang sama.
Butuh pyarrow, requests, numpy, networkx, scipy, shapely."""
import io,sys,json,re,math,concurrent.futures as cf,pickle,os
import numpy as np, networkx as nx
from shapely import wkb
from shapely.geometry import LineString,box,Polygon
from shapely.ops import unary_union
from scipy.spatial import cKDTree
SINI=os.path.dirname(os.path.abspath(__file__));MENTAH=os.path.join(SINI,"..","build","peta")
_ATAS,_BAWAH=["id","geometry","bbox","class"],["names","subtype"]
TEMA=[("theme=transportation/type=segment","jalan",_ATAS+_BAWAH+["road_flags"]),("theme=base/type=water","air",_ATAS+_BAWAH),("theme=base/type=land_use","lahan",_ATAS+_BAWAH)]
B="https://overturemaps-us-west-2.s3.amazonaws.com/"; R="release/2026-12-16.0/"
C={"serang":[106.1503,-6.1169],"jakarta":[106.8270,-6.1800],"bandung":[107.6095,-6.9205],"cirebon":[108.5580,-6.7120],"semarang":[110.4130,-6.9800],"yogyakarta":[110.3660,-7.7950],"solo":[110.8230,-7.5700],"surabaya":[112.7390,-7.2590],"malang":[112.6250,-7.9750],"banyuwangi":[114.3720,-8.2110]}
H=.022 # setengah lebar daerah yang diambil, derajat
class Berkas(io.RawIOBase):
    def __init__(s,k,n): s.k,s.n,s.p,s.tail=k,n,0,None
    def readable(s): return True
    def seekable(s): return True
    def seek(s,o,w=0): s.p=o if w==0 else (s.p+o if w==1 else s.n+o); return s.p
    def tell(s): return s.p
    def size(s): return s.n
    def read(s,n=-1):
        if n<0: n=s.n-s.p
        a,b=s.p,min(s.p+n,s.n)
        if s.tail and a>=s.n-len(s.tail): d=s.tail[a-(s.n-len(s.tail)):b-(s.n-len(s.tail))]
        else: d=S.get(B+s.k,headers={"Range":"bytes=%d-%d"%(a,b-1)},timeout=120).content
        s.p=b; return d
def keys(t):
    x=S.get(B,params={"list-type":2,"max-keys":1000,"prefix":R+t+"/"}).text
    return [(k,int(n)) for k,n in re.findall(r"<Key>([^<]+)</Key>.*?<Size>(\d+)",x)]
def hit(mn,mx,c): return mn[0]<=c[0]+H and mx[0]>=c[0]-H and mn[1]<=c[1]+H and mx[1]>=c[1]-H
def foot(kn):
    f=Berkas(*kn); f.tail=S.get(B+kn[0],headers={"Range":"bytes=%d-"%max(0,kn[1]-3000000)},timeout=120).content
    p=pq.ParquetFile(f); m=p.metadata; out=[]
    idx={m.row_group(0).column(i).path_in_schema:i for i in range(m.num_columns)}
    for g in range(m.num_row_groups):
        r=m.row_group(g); s=lambda n:r.column(idx["bbox."+n]).statistics
        mn=(s("xmin").min,s("ymin").min); mx=(s("xmax").max,s("ymax").max)
        if any(hit(mn,mx,c) for c in C.values()): out.append(g)
    return kn,out,f.tail
def baca(a):
    kn,g,tail,cols=a; f=Berkas(*kn); f.tail=tail; p=pq.ParquetFile(f)
    t=p.read_row_group(g,columns=cols)
    bb=t["bbox"].combine_chunks(); X=[bb.field(n).to_numpy(zero_copy_only=False) for n in("xmin","xmax","ymin","ymax")]
    res=[]
    for n,c in C.items():
        m=(X[0]<=c[0]+H)&(X[1]>=c[0]-H)&(X[2]<=c[1]+H)&(X[3]>=c[1]-H)
        if m.any(): res.append((n,t.filter(pa.array(m)).to_pylist()))
    return res
def unduh():
    global S,pq,pa
    import requests,pyarrow as pa,pyarrow.parquet as pq
    S=requests.Session(); S.mount("https://",requests.adapters.HTTPAdapter(pool_maxsize=64,max_retries=4)); os.makedirs(MENTAH,exist_ok=True)
    for t,name,cols in TEMA:
        with cf.ThreadPoolExecutor(24) as ex:
            jobs=[(kn,g,tl,cols) for kn,gs,tl in ex.map(foot,keys(t)) for g in gs]
            D={n:[] for n in C}
            for res in ex.map(baca,jobs):
                for n,rows in res: D[n]+=rows
        pickle.dump(D,open(os.path.join(MENTAH,name+".pkl"),"wb")); print(name,{n:len(v) for n,v in D.items()})
# geser (m timur, m selatan), skala, sungai dari-ke (m game), taman: nama
W={
"serang":(200,70,6.5,((-26,-96),(-26,96)),["Alun-Alun Serang","Alun-alun Kabupaten Serang"]),
"jakarta":(600,290,6.5,((72,-112),(142,65)),["Monas Selatan"]),
"bandung":(30,60,6.5,((-42,-96),(4,96)),["Alun-Alun Kota Bandung"]),
"cirebon":(200,-40,6.5,((-107,112),(139,-76)),["Alun-Alun Kejaksan"]),
"semarang":(520,800,6.5,((-144,-26),(21,-96)),["Lapangan Simpang Lima"]),
"yogyakarta":(200,530,8.5,((25,-97),(83,97)),["Alun-Alun Utara Yogyakarta"]),
"solo":(583,194,6.5,((23,-96),(142,42)),["Alun-alun utara"]),
"surabaya":(170,60,6.5,((-49,-96),(143,45)),["Taman Apsari"]),
"malang":(780,528,6.5,((-24,-96),(143,86)),["Alun-Alun Merdeka"]),
"banyuwangi":(140,0,6.5,((-56,-96),(143,54)),["Taman Sritanjung"])}
KL={"motorway":0,"trunk":1,"primary":1,"secondary":2,"tertiary":3,"unclassified":4,"residential":4,"living_street":5}
J=box(-170,-120,170,120)
def geo(s): return [s] if s.geom_type in("LineString","Polygon") else list(getattr(s,"geoms",[]))
def petik(pilih):
    R,A,L=[pickle.load(open(os.path.join(MENTAH,t[1]+".pkl"),"rb")) for t in TEMA]
    for n,(ex,sy,S,(a,b),tm) in W.items():
        if pilih and n not in pilih:continue
        c=C[n];kx=111320*math.cos(math.radians(c[1]))
        q=lambda t:(((t[0]-c[0])*kx-ex)/S,((c[1]-t[1])*110574-sy)/S)
        jalan=[];rel=[]
        for r in R[n]:
            s=wkb.loads(r["geometry"]);cl=r["class"]
            if s.geom_type!="LineString":continue
            g=LineString([q(t) for t in s.coords]).intersection(J)
            for p in geo(g):
                if p.geom_type!="LineString" or p.length<.05:continue
                pts=[[round(x,1),round(y,1)] for x,y in p.simplify(.12).coords]
                if cl in KL: 
                    flags=[v for f in (r["road_flags"] or []) for v in (f.get("values") or [])]
                    jalan.append([KL[cl],(r["names"] or {}).get("primary") or "",pts,int("is_link" in flags)])
                elif r["subtype"]=="rail" and cl=="standard_gauge": rel.append(pts)
        # sungai: jalur terpendek di jaringan garis air
        G=nx.Graph();P=[];own=[]
        for k,w in enumerate(A[n]):
            for s in geo(wkb.loads(w["geometry"])):
                if s.geom_type!="LineString":continue
                pt=[q(t) for t in s.coords];bobot={"river":1,"canal":1.3,"stream":1.5}.get(w["class"],4)
                last=None
                for t in pt:
                    i=len(P);P.append(t);own.append(k)
                    if last is not None:G.add_edge(last,i,w=math.dist(P[last],t)*bobot)
                    last=i
        T=cKDTree(P)
        for i,j in T.query_pairs(20 if n=="cirebon" else 2.5):
            if own[i]!=own[j]:G.add_edge(i,j,w=math.dist(P[i],P[j])*3+.01)
        i,j=T.query(a)[1],T.query(b)[1]
        try: path=[P[k] for k in nx.shortest_path(G,i,j,weight="w")]
        except nx.NetworkXNoPath: print(n,"SUNGAI PUTUS",P[i],P[j]);path=[P[i],P[j]]
        path=[[round(x,1),round(y,1)] for x,y in LineString(path).simplify(.15).coords]
        nama={}
        for k in nx.shortest_path(G,i,j,weight="w") if len(path)>2 else []:
            nm=(A[n][own[k]]["names"] or {}).get("primary") or "";nama[nm]=nama.get(nm,0)+1
        ta=[Polygon([q(t) for t in s.exterior.coords]) for l in L[n] if ((l["names"] or {}).get("primary") in tm) for s in geo(wkb.loads(l["geometry"])) if s.geom_type=="Polygon"]
        u=unary_union(ta);ta=[[round(x,1),round(y,1)] for x,y in u.convex_hull.exterior.coords]
        d=dict(skala=S,jalan=jalan,sungai=path,taman=ta,rel=rel if n=="jakarta" else [])
        json.dump(d,open(os.path.join(SINI,"peta",n+".json"),"w"),separators=(",",":"),ensure_ascii=False)
        print(n,len(jalan),"sungai",len(path),"jauh ujung",round(math.dist(path[0],a)),round(math.dist(path[-1],b)),nama,"taman",[round(v) for v in u.bounds])
if __name__=="__main__":
    unduh() if sys.argv[1:]==["unduh"] else petik(sys.argv[1:])
