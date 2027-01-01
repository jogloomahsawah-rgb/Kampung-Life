#!/usr/bin/env python3
"""Merancang tata letak tiap kota dari peta nyata dan menulis data/kota/<id>.json.
   python3 tools/rancang_kota.py [id ...] [--gambar /tmp/peta]
Jalan, nama jalan, dan sungai diambil dari tools/peta/<id>.json (© OpenStreetMap contributors dan Overture Maps
Foundation, lisensi ODbL; lihat tools/ambil_peta.py), diperkecil sekitar 1:6,5. Masjid agung, pasar, pusat belanja,
dan alun-alun ditaruh di tepi jalan terdekat dari letak aslinya. Sawah, rumah, dan tempat desa lainnya rekaan.
Butuh numpy, networkx, scipy, scikit-image, shapely, Pillow. Setelah ini jalankan tools/panggang.sh."""
import json,math,os,sys
os.environ.setdefault("OPENBLAS_NUM_THREADS","1")
import numpy as np, networkx as nx
from shapely.geometry import LineString,Polygon,Point
from shapely.ops import linemerge
from scipy import ndimage as nd
from scipy.spatial import cKDTree
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from jaring_kota import Jaring,contoh,jarak_seg,lunak,panjang,sungai
AKAR=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..")
SUNGAI=4.0;V=lambda x,y:np.array([x,y],float)
# batas & sisi = letak batas desa-kota (sisi 1: kota di timur), utama & raya = jalan besar kota dan jalan masuk desa,
# tanda = letak nyata dalam meter gim: (nama yang tampil, x, z). Tanda "mal" tidak memakai nama aslinya.
KOTA={
"serang":dict(batas=-20,sisi=1,utama="Jalan Jenderal Ahmad Yani",tanda=dict(masjid=("Masjid Agung Serang",-49,8),mal=("",24,0),pasar=("",20,-45))),
"jakarta":dict(mekar=0,batas=40,sisi=-1,utama="Jalan Medan Merdeka Selatan",raya="Jalan Kramat Kwitang",tanda=dict(pasar=("Pasar Gondangdia",5,29),mal=("",-70,10),masjid=("",79,25),taman=("Monas",-62,-59))),
"bandung":dict(batas=30,sisi=-1,utama="Jalan Asia Afrika",tanda=dict(masjid=("Masjid Raya Bandung",-70,14),pasar=("Pasar Baru",-97,-60),mal=("",-65,52),taman=("Alun-alun Bandung",-46,14))),
"cirebon":dict(batas=-40,sisi=1,utama="Jalan Siliwangi",tanda=dict(masjid=("Masjid Raya At-Taqwa",-16,-21),pasar=("Pasar Pagi",24,36),mal=("",54,60),taman=("Alun-alun Kejaksan",-6,-34))),
"semarang":dict(batas=-20,sisi=1,utama="Jalan Pandanaran",raya="Jalan Pandanaran",tanda=dict(masjid=("Masjid Baiturrahman",78,29),mal=("",105,27),pasar=("",53,28),taman=("Simpang Lima",89,53))),
"yogyakarta":dict(lebar=["Jalan Margo Mulyo"],batas=32,sisi=-1,utama="Jalan Malioboro",raya="Jalan Sultan Agung",tanda=dict(pasar=("Pasar Beringharjo",-18,-10),mal=("",-55,-43),masjid=("",100,17),taman=("Alun-alun Utara",-44,55))),
"solo":dict(batas=50,sisi=-1,utama="Jalan Brigadir Jenderal Slamet Riyadi",tanda=dict(masjid=("Masjid Agung Surakarta",-19,43),pasar=("Pasar Gede",58,-45),mal=("",-40,20),taman=("Alun-alun Utara",8,50))),
"surabaya":dict(mekar=0,batas=58,sisi=-1,utama="Jalan Tunjungan",tanda=dict(pasar=("Pasar Genteng",1,-14),mal=("",-6,59),masjid=("Masjid Attawwabun",-1,55),taman=("Taman Apsari",38,72))),
"malang":dict(batas=45,sisi=-1,utama="Jalan Jenderal Basuki Rachmat",tanda=dict(masjid=("Masjid Agung Jami",-34,44),pasar=("Pasar Splendid",-14,-35),mal=("",-25,27),taman=("Alun-alun Merdeka",-21,48))),
"banyuwangi":dict(batas=-16,sisi=1,utama="Jalan Panglima Besar Sudirman",tanda=dict(masjid=("Masjid Agung Baiturrahman",-9,-25),pasar=("Pasar Banyuwangi",25,-4),mal=("",60,30),taman=("Taman Sritanjung",8,-23))),
}
LEBAR={1:(8.6,2.4),2:(7.8,2.2),3:(7,2.0),4:(5.6,1.5),5:(3.4,0)}
def halus(pts):
    out=[]
    for i in range(len(pts)-1):
        a,b=pts[i],pts[i+1];p=pts[i-1] if i else a*2-b;q=pts[i+2] if i+2<len(pts) else b*2-a
        n=max(2,int(np.linalg.norm(a-b)/3))
        t=(np.arange(n)/n)[:,None]
        out.append(.5*(2*a+(b-p)*t+(2*p-5*a+4*b-q)*t*t+(3*a-p-3*b+q)*t**3))
    return np.concatenate(out+[pts[-1:]])
def jarak(P,path): return jarak_seg(np.atleast_2d(P),path)[0]
def tangen(P): d=np.gradient(P,axis=0);return d/np.maximum(np.linalg.norm(d,axis=1),1e-9)[:,None]
def panjangkan(p,X=170,Y=118):
    """ujung sungai diteruskan sampai keluar peta"""
    for _ in range(2):
        a=p[-1];arah=p[-1]-p[-12];arah/=np.linalg.norm(arah)
        if abs(a[0])<X-10 and abs(a[1])<Y-8:
            tepi=V(0,math.copysign(1,a[1])) if Y-abs(a[1])<X-abs(a[0]) else V(math.copysign(1,a[0]),0)
            tambah=[a]
            while abs(tambah[-1][0])<X and abs(tambah[-1][1])<Y:
                arah=arah*.9+tepi*.1;arah/=np.linalg.norm(arah);tambah.append(tambah[-1]+arah)
            p=np.r_[p,np.array(tambah[1:])]
        p=p[::-1]
    return p
class Kota:
    def __init__(s,nama,d,benih=0):
        s.nama,s.c=nama,KOTA[nama];s.d=d;s.b,s.sisi=s.c["batas"],s.c["sisi"];s.rng=np.random.default_rng(benih)
        for j in d["jalan"]:j[1]=j[1].replace("Jl. ","Jalan ").strip()
        s.longgarkan(d)
        s.S=panjangkan(sungai(d["sungai"]));s.hijau=Polygon(d["taman"]).buffer(1.5)
        s.N=Jaring(d,s.S);s.G=s.N.G
        s.jauhkan();s.kecil();s.buang_putus();s.pecah();s.susun()
    def longgarkan(s,d):
        """jalan di gim lebih lebar daripada skalanya, jadi daerah alun-alun dimekarkan halus supaya tetap muat"""
        s.pusat=V(*s.c["tanda"].get("taman",("",*Polygon(d["taman"]).centroid.coords[0]))[1:]);A,R=s.c.get("mekar",9.0),15.0
        def m(p):
            p=np.asarray(p,float);v=p-s.pusat;r=np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-6)
            return p+v/r*A*(r/R)*np.exp(1-r/R)
        s.mekar=m
        for j in d["jalan"]:j[2]=m(contoh(j[2],1.5)) if len(j[2])>1 else j[2]
        d["sungai"]=m(contoh(d["sungai"],1.0));d["taman"]=m(d["taman"]);d["rel"]=[m(contoh(r,2.0)) for r in d["rel"]]
    def dalam(s,p): return (p[...,0]-s.b)*s.sisi
    # --- sungai
    def jauhkan(s):
        G=s.G;R=11.5
        def dorong(P,kunci=None):
            D,tanda,dekat=jarak_seg(P,s.S);return D,np.sign(tanda),dekat
        for v,a in G.nodes(data="at"):
            D,t,q=dorong(a[None])
            if D[0]<R and D[0]>.5 : G.nodes[v]["at"]=q[0]+(a-q[0])/D[0]*R
        ST=tangen(s.S)
        for a,b,e in G.edges(data=True):
            s.N.tarik(a,b,e);P=contoh(e["pts"])
            for _ in range(3):
                D,t,q=dorong(P)
                i=np.linalg.norm(s.S[None]-q[:,None],axis=2).argmin(1)
                sejajar=np.abs((tangen(P)*ST[i]).sum(1))>.72
                sejajar=nd.binary_closing(sejajar,iterations=4)
                lewat=np.nonzero(np.diff(t))[0]
                bebas=np.ones(len(P),bool)
                for x in lewat:
                    if D[x]<3:bebas[max(0,x-9):x+10]=False
                m=(D<R)&sejajar&bebas&(D>.3);m[0]=m[-1]=False
                if not m.any():break
                P[m]=q[m]+(P[m]-q[m])/D[m][:,None]*R
                P=contoh(lunak(P,2.5))
            e["pts"]=P
    # --- jalan kecil
    def garis_semua(s): return [contoh(e["pts"],1.5) for _,_,e in s.G.edges(data=True)]
    def kecil(s):
        G=s.G;kel={}
        for kl,nm,p,l in s.d["jalan"]:
            if kl in(4,5) and not l:kel.setdefault((kl,nm),[]).append(LineString(p))
        kand=[]
        for (kl,nm),ls in kel.items():
            g=linemerge(ls) if len(ls)>1 else ls[0]
            for l in (g.geoms if hasattr(g,"geoms") else [g]):
                if l.length>18:kand.append((kl,nm,lunak(contoh(l.coords),2.0)))
        # sambungkan jalan tanpa nama berurutan: cukup pakai garis apa adanya
        s.tambahan=0
        while True:
            net=np.concatenate(s.garis_semua());T=cKDTree(net);best=None
            for kl,nm,P in kand:
                D=T.query(P)[0];desa=s.dalam(P)<0
                jauh=np.where(desa,34.,29.)
                kena=np.nonzero(D<2.6)[0]
                batas=[0]+list(kena)+[len(P)-1]
                for i,j in zip(batas[:-1],batas[1:]):
                    if j-i<18:continue
                    Q=P[i:j+1];q=D[i:j+1];L=j-i;u=np.arange(L+1)
                    awal,akhir=i in kena,j in kena
                    if not awal and not akhir:continue
                    ke=np.minimum(u if awal else 1e9,(L-u) if akhir else 1e9)
                    mau=np.minimum(jauh[i:j+1],ke*.72)
                    rusak=np.nonzero(q<mau)[0]
                    if len(rusak):
                        if awal and not akhir or awal and rusak[0]>28:   # potong jadi jalan buntu sebelum mepet
                            L=rusak[0]-1;Q=Q[:L+1];akhir=False
                            if L<20:continue
                        else:continue
                    DS,t,_=jarak_seg(Q,s.S)
                    if (DS<11).mean()>.4 or (not akhir and DS[-1]<12) or (not awal and DS[0]<12):continue
                    inti=(np.abs(Q[:,0])<132)&(np.abs(Q[:,1])<84)
                    if inti.sum()<18:continue
                    if not (awal and akhir) and inti.sum()<24:continue
                    nilai=inti.sum()*(1.6 if awal and akhir else .7)*(1.25 if nm else 1)*(1 if kl==4 else .85)
                    if awal and akhir and np.linalg.norm(Q[0]-Q[-1])<20:continue
                    if LineString(Q).intersection(s.hijau).length>6:continue
                    if best is None or nilai>best[0]:best=(nilai,kl,nm,Q,awal,akhir)
            if best is None or s.tambahan>17:break
            _,kl,nm,Q,awal,akhir=best;s.tambahan+=1
            a=s.sambung(Q[0]) if awal else s.simpul(Q[0])
            b=s.sambung(Q[-1]) if akhir else s.simpul(Q[-1])
            e=dict(pts=Q,nama=nm,kelas=kl)
            if a==b:continue
            G.add_edge(a,b,**e);s.N.tarik(a,b,G[a][b][max(G[a][b])])
    def simpul(s,at):
        n=max(s.G.nodes)+1;s.G.add_node(n,at=np.array(at,float));return n
    def sambung(s,p):
        G=s.G;v=min(G,key=lambda v:np.linalg.norm(G.nodes[v]["at"]-p))
        if np.linalg.norm(G.nodes[v]["at"]-p)<8:return v
        best=None
        for a,b,k,e in G.edges(keys=True,data=True):
            P=contoh(e["pts"]);D=np.linalg.norm(P-p,axis=1);i=int(D.argmin())
            if best is None or D[i]<best[0]:best=(D[i],a,b,k,e,P,i)
        _,a,b,k,e,P,i=best
        i=min(max(i,1),len(P)-2);n=s.simpul(P[i]);sisa={x:y for x,y in e.items() if x!="pts"}
        if np.linalg.norm(P[0]-G.nodes[a]["at"])>np.linalg.norm(P[0]-G.nodes[b]["at"]):a,b=b,a
        G.remove_edge(a,b,k);G.add_edge(a,n,pts=P[:i+1],**sisa);G.add_edge(n,b,pts=P[i:],**sisa);return n
    # --- hanya jaringan yang tersambung di dalam daerah bermain
    def buang_putus(s):
        G=s.G;H=nx.Graph();potong=[]
        for a,b,k,e in G.edges(keys=True,data=True):
            P=contoh(e["pts"])
            if np.linalg.norm(P[0]-G.nodes[a]["at"])>np.linalg.norm(P[0]-G.nodes[b]["at"]):P=P[::-1]
            e["pts"]=P;I=(np.abs(P[:,0])<125)&(np.abs(P[:,1])<73)
            ru=[];i=0
            while i<len(P):
                if I[i]:
                    j=i
                    while j+1<len(P) and I[j+1]:j+=1
                    ru.append((i,j));i=j
                i+=1
            for i,j in ru:
                n=("r",a,b,k,i);H.add_node(n,L=j-i)
                if i==0:H.add_edge(n,a)
                if j==len(P)-1:H.add_edge(n,b)
            potong.append((a,b,k,ru,len(P)))
        K=max(nx.connected_components(H),key=lambda c:sum(H.nodes[n].get("L",0) for n in c))
        for a,b,k,ru,n in potong:
            ok=[("r",a,b,k,i) in K for i,j in ru]
            if not ru or all(ok):continue
            e=dict(G[a][b][k]);P=e.pop("pts");G.remove_edge(a,b,k)
            if not any(ok):continue
            # sisakan bagian yang tersambung saja
            baik=[r for r,o in zip(ru,ok) if o];i,j=baik[0][0],baik[-1][1]
            i=0 if i==0 else max(0,i-10);j=n-1 if j==n-1 else min(n-1,j+10)
            Q=P[i:j+1];G.add_edge(a if i==0 else s.simpul(Q[0]),b if j==n-1 else s.simpul(Q[-1]),pts=Q,**e)
        for a,b,k,e in list(G.edges(keys=True,data=True)):
            P=e["pts"]
            if ((np.abs(P[:,0])>146)|(np.abs(P[:,1])>98)).all():G.remove_edge(a,b,k)
        G.remove_nodes_from([v for v in list(G) if G.degree(v)==0])
    # --- potong di batas desa-kota
    def pecah(s):
        G=s.G
        for a,b,k,e in list(G.edges(keys=True,data=True)):
            P=e["pts"]
            if np.linalg.norm(P[0]-G.nodes[a]["at"])>np.linalg.norm(P[0]-G.nodes[b]["at"]):P=P[::-1]
            kota=s.dalam(P)>0
            # abaikan potongan pendek
            while True:
                g=np.nonzero(np.diff(kota.astype(int)))[0];seg=np.r_[0,g+1,len(P)]
                L=np.diff(seg)
                if len(L)==1 or L.min()>=14:break
                i=int(L.argmin());kota[seg[i]:seg[i+1]]=~kota[seg[i]]
            sisa={x:y for x,y in e.items() if x!="pts"};G.remove_edge(a,b,k)
            mulai=a
            for i,(x,y) in enumerate(zip(seg[:-1],seg[1:])):
                akhir=b if i==len(seg)-2 else s.simpul(P[y])
                G.add_edge(mulai,akhir,pts=P[x:min(y,len(P)-1)+1],kota=bool(kota[x]),**sisa);mulai=akhir
    # --- rangkai sisi jadi jalan
    def kendali(s,P):
        for jar in (15,11,8,6):
            n=max(1,round(panjang(P)/jar));c=contoh(P,1.0);i=np.round(np.linspace(0,len(c)-1,n+1)).astype(int);q=c[i]
            if n==1 or jarak(c,halus(q)).max()<.9:break
        return q
    def susun(s):
        G=s.G;sisi={}
        for a,b,k,e in G.edges(keys=True,data=True):
            P=e["pts"]
            if np.linalg.norm(P[0]-G.nodes[a]["at"])>np.linalg.norm(P[0]-G.nodes[b]["at"]):P=P[::-1]
            P=P.copy();P[0]=G.nodes[a]["at"];P[-1]=G.nodes[b]["at"]
            sisi[len(sisi)]=dict(a=a,b=b,P=P,kota=e["kota"],kelas=min(5,max(1,e["kelas"])),nama=e["nama"],L=panjang(P))
        pakai=set();jalan=[]
        def lanjut(i,v,dipakai):
            e=sisi[i];P=e["P"] if e["b"]==v else e["P"][::-1]
            ar=P[-1]-P[max(0,len(P)-8)];ar/=max(1e-9,np.linalg.norm(ar));best=None
            for j,f in sisi.items():
                if j in dipakai or f["kota"]!=e["kota"] or v not in(f["a"],f["b"]) or f["a"]==f["b"]:continue
                if (f["kelas"]>3)!=(e["kelas"]>3):continue
                Q=f["P"] if f["a"]==v else f["P"][::-1];br=Q[min(7,len(Q)-1)]-Q[0];br/=max(1e-9,np.linalg.norm(br))
                c=float(ar@br);sama=f["nama"]==e["nama"] and e["nama"]!=""
                if c<((.75 if e['nama']==s.c['utama'] else .5) if sama else .8) or (not sama and (e["nama"] and f["nama"])):continue
                if best is None or c+sama*2>best[0]:best=(c+sama*2,j,f["b"] if f["a"]==v else f["a"])
            return best
        for i in sorted(sisi,key=lambda i:(sisi[i]["nama"]!=s.c["utama"],sisi[i]["kelas"],-sisi[i]["L"])):
            if i in pakai:continue
            pakai.add(i);rantai=[(i,sisi[i]["a"],sisi[i]["b"])]
            for ujung in (1,0):
                while True:
                    j,a,b=rantai[-1] if ujung else rantai[0];v=b if ujung else a
                    if sum(1 for r in rantai for x in r[1:] if x==v)>1:break
                    n=lanjut(j,v,pakai)
                    if not n:break
                    _,j,u=n;pakai.add(j)
                    if ujung:rantai.append((j,v,u))
                    else:rantai.insert(0,(j,u,v))
            pts=[];kl={};nm={}
            for j,a,b in rantai:
                e=sisi[j];P=e["P"] if e["a"]==a else e["P"][::-1];q=s.kendali(P);pts+=list(q if not pts else q[1:])
                kl[e["kelas"]]=kl.get(e["kelas"],0)+e["L"];nm[e["nama"]]=nm.get(e["nama"],0)+e["L"]
            nama=max((n for n in nm if n),key=lambda n:nm[n],default="")
            jalan.append(dict(nama=nama,kelas=max(kl,key=kl.get),kota=sisi[i]["kota"],pts=np.array(pts)))
        # raya: jalan desa terbesar yang menyentuh batas; utama: jalan kota yang dipilih
        for j in jalan:
            j["P"]=halus(j["pts"]);I=(np.abs(j["P"][:,0])<124)&(np.abs(j["P"][:,1])<72);j["L"]=float(I[:-1]@np.linalg.norm(np.diff(j["P"],axis=0),axis=1))
        ut=[j for j in jalan if j["kota"] and j["nama"]==s.c["utama"]]
        if not ut:raise ValueError("utama "+str(sorted({j["nama"] for j in jalan if j["kota"]})))
        ut=max(ut,key=lambda j:j["L"])
        def nilai(j):
            if j["nama"]==s.c.get("raya"):return 1e9+j["L"]
            e=min(abs(s.dalam(j["pts"][0])),abs(s.dalam(j["pts"][-1])))
            return min(j["L"],110)*(1.5 if e<1.5 else .2)*{1:1.3,2:1.1,3:1}.get(j["kelas"],.3)
        ry=max((j for j in jalan if not j["kota"]),key=nilai)
        if abs(s.dalam(ry["pts"][0]))<abs(s.dalam(ry["pts"][-1])):ry["pts"]=ry["pts"][::-1];ry["P"]=halus(ry["pts"])
        if abs(s.dalam(ut["pts"][-1]))<abs(s.dalam(ut["pts"][0])):ut["pts"]=ut["pts"][::-1];ut["P"]=halus(ut["pts"])
        # tikungan tajam di ujung jalan utama jadi jalan sendiri
        q=ut["pts"];tik=[i for i in range(1,len(q)-1) if (q[i]-q[i-1])@(q[i+1]-q[i])<.7*np.linalg.norm(q[i]-q[i-1])*np.linalg.norm(q[i+1]-q[i])]
        for i in tik:
            a,b=sorted((q[:i+1],q[i:]),key=panjang)
            if panjang(a)<30:
                jalan.append(dict(ut,pts=a,P=halus(a),L=panjang(a)));ut["pts"]=b;ut["P"]=halus(b);ut["L"]-=panjang(a);break
        sisa=[j for j in jalan if j is not ry and j is not ut];sisa.sort(key=lambda j:(j["kota"],j["kelas"],-j["L"]))
        s.J=[ry,ut]+sisa
        gang=iter(["Gang Melati","Gang Kenanga","Gang Mawar","Gang Anggrek","Gang Dahlia","Gang Cempaka","Gang Flamboyan","Gang Teratai","Gang Seruni","Gang Kamboja","Gang Wijaya","Gang Nusa Indah","Gang Bugenvil","Gang Asoka","Gang Tanjung","Gang Kemuning","Gang Sawo","Gang Jambu","Gang Mangga","Gang Rambutan","Gang Manggis","Gang Salak","Gang Duku","Gang Delima"])
        for n,j in enumerate(s.J):
            kl=j["kelas"]
            if j["kota"]:
                j["w"],j["side"]=LEBAR[kl];j["kind"]="asphalt" if kl<5 else "paving"
                if j is ut or j["nama"] in s.c.get("lebar",[]):j["w"],j["side"]=14,3.0
            else:
                j["side"]=0;j["w"]={1:7,2:6.4,3:5.6}.get(kl,3.2);j["kind"]="asphalt" if kl<4 else ("paving" if n%2 else "dirt")
                if j is ry:j["w"]=7
            j["peran"]="raya" if j is ry else ("utama" if j is ut else ("kota" if j["kota"] else "desa"))
            if not j["nama"]:j["nama"]=next(gang)
    # --- bidang jarak: kisi 0,5 m
    def bidang(s):
        s.xs=np.arange(-150,150.1,.5);s.zs=np.arange(-100,100.1,.5)
        g=np.stack(np.meshgrid(s.xs,s.zs),-1).reshape(-1,2)
        def jar(daftar):
            D=np.full(len(g),1e9);kel={}
            for p,l in daftar:kel.setdefault(round(l,2),[]).append(contoh(p,.25))
            for l,ps in kel.items():D=np.minimum(D,cKDTree(np.concatenate(ps)).query(g)[0]-l)
            return D.reshape(len(s.zs),len(s.xs))
        s.DJ=jar([(j["P"],j["w"]/2+j["side"]) for j in s.J]);s.DS=jar([(s.S,0)])
        if len(s.rel):s.DJ=np.minimum(s.DJ,jar([(s.rel,4.8)]))
    def jalur_rel(s):
        """rel layang: semua sepur nyata dirata-rata jadi satu garis utara-selatan"""
        if not s.d["rel"]:return []
        p=np.concatenate([contoh(r,.5) for r in s.d["rel"]]);zs=np.arange(-112,112.1,4);x=[]
        for z in zs:
            m=np.abs(p[:,1]-z)<2.5;x.append(p[m,0].mean() if m.any() else np.nan)
        x=np.array(x);ok=~np.isnan(x);x=np.interp(zs,zs[ok],x[ok]);x=nd.gaussian_filter1d(x,1.5,mode="nearest")
        return s.kendali(np.c_[x,zs])
    def ambil(s,D,P):
        P=np.atleast_2d(P);return nd.map_coordinates(D,[(P[:,1]+100)*2,(P[:,0]+150)*2],order=1,mode="nearest")
    def jalan_d(s,P): return s.ambil(s.DJ,P)
    # --- bangunan
    def bebas(s,at,yaw,size,jl=.5,antar=1.6,pintu=True,tepi=(124,72)):
        P=titik(at,yaw,size)
        if np.abs(P[:,0]).max()>tepi[0] or np.abs(P[:,1]).max()>tepi[1]:return False
        if s.jalan_d(P).min()<jl or s.ambil(s.DS,P).min()<SUNGAI+2.4:return False
        for o in s.kotak:
            if np.linalg.norm(at-o["at"])>(math.hypot(*size)+math.hypot(*o["size"]))/2+8:continue
            for A,B in((P,o),(titik(o["at"],o["yaw"],o["size"]),dict(at=at,yaw=yaw,size=size))):
                f=arah(B["yaw"]);r=V(f[1],-f[0]);q=A-B["at"]
                if (np.maximum(np.abs(q@r)-B["size"][0]/2,np.abs(q@f)-B["size"][1]/2)<antar).any():return False
            if "pintu" in o and np.linalg.norm(P-o["pintu"],axis=1).min()<3.8:return False
            if pintu:
                q=at+arah(yaw)*(size[1]/2+1.2);f=arah(o["yaw"]);r=V(f[1],-f[0])
                if max(abs((q-o["at"])@r)-o["size"][0]/2,abs((q-o["at"])@f)-o["size"][1]/2)<2.4:return False
        return True
    def taruh(s,nama,at,yaw,size,pintu=True):
        o=dict(at=at,yaw=yaw,size=size,nama=nama)
        if pintu:o["pintu"]=at+arah(yaw)*(size[1]/2+1.2)
        s.kotak.append(o);return o
    def di_jalan(s,nama,size,sasaran,kota=None,lebar=0,maks=75):
        """tempat kosong di tepi jalan yang paling dekat dengan sasaran; kota None = boleh di kedua sisi batas"""
        best=None
        for j in s.J:
            if j["w"]<lebar:continue
            p=j["P"]
            for i in range(1,len(p)-1):
                m=p[i]
                if (kota is not None and (s.dalam(m)>0)!=kota) or abs(s.dalam(m))<4 or abs(m[0])>122 or abs(m[1])>70:continue
                if np.linalg.norm(m-sasaran)-30>(best[0] if best else maks):continue
                t=p[i+1]-p[i-1];t=t/np.linalg.norm(t)
                for sisi in(1,-1):
                    out=V(t[1],-t[0])*sisi
                    for mundur in(.7,1.6,3.0,5.0):
                        at=m+out*(j["w"]/2+j["side"]+mundur+size[1]/2);n=np.linalg.norm(at-sasaran)+mundur
                        if n>=(best[0] if best else maks):continue
                        yaw=math.degrees(math.atan2(-out[0],-out[1]))
                        if s.bebas(at,yaw,size):best=(n,at,yaw)
        if not best:raise ValueError(nama)
        o=s.taruh(nama,best[1],best[2],size);o["jauh"]=float(np.linalg.norm(best[1]-sasaran));return o
    def lahan(s,nama,size,sasaran,yaw=0.0,jl=.8,radius=75,antar=1.6,pintu=False,putar=(0,90)):
        for r in np.arange(0,radius,1.5):
            for a in s.rng.uniform(0,6.28,1+int(r*1.2)):
                at=sasaran+V(math.cos(a),math.sin(a))*r
                for y in [yaw+p for p in putar]:
                    if s.dalam(at)<-12 and s.bebas(at,y,size,jl,antar,pintu):return s.taruh(nama,at,y,size,pintu)
        raise ValueError(nama)
    def cari_taman(s):
        """persegi kosong terbesar di dekat alun-alun yang asli"""
        pus=s.pusat
        B=(s.DJ>.3)&(s.DS>SUNGAI+3);X,Z=np.meshgrid(s.xs,s.zs);B&=(s.dalam(np.stack([X,Z],-1))>6)&(np.abs(X)<122)&(np.abs(Z)<71)
        I=np.pad((~B).astype(int).cumsum(0).cumsum(1),((1,0),(1,0)));best=None
        for w in range(20,45,2):
            for h in range(16,33,2):
                if w>h*1.9 or h>w*1.15:continue
                a,b=w*2,h*2
                K=I[b:,a:]-I[:-b,a:]-I[b:,:-a]+I[:-b,:-a]
                zz,xx=np.nonzero(K==0)
                if not len(zz):continue
                c=np.c_[s.xs[xx]+w/2-.25,s.zs[zz]+h/2-.25];D=np.linalg.norm(c-pus,axis=1);i=int(D.argmin())
                n=math.sqrt(w*h)*1.0-D[i]*.85
                if best is None or n>best[0]:best=(n,c[i],(float(w),float(h)),float(D[i]))
        if not best:raise ValueError("taman")
        return dict(at=best[1],yaw=0.0,size=best[2],jauh=best[3])
    def tempat(s):
        s.kotak=[];s.rel=s.jalur_rel();s.bidang();W=144+s.b*s.sisi                         # lebar desa
        d=lambda x,y:V(s.b+s.sisi*(x-21)*W/165*.93,y)                  # letak di Sukaraja -> desa ini
        k=lambda x,y:V(s.b+s.sisi*(x-21)*(144-s.b*s.sisi)/123,y)
        T=s.T={};tanda=s.c["tanda"];s.nama_tempat={}
        s.taman=s.cari_taman();s.taruh("taman",s.taman["at"],0.0,s.taman["size"],False)
        if s.taman["jauh"]<30 and "taman" in tanda:s.nama_tempat["Alun-alun"]=tanda["taman"][0]
        def nyata(kunci,jenis,size,cadangan,kota,lebar=0):
            nm,x,z=tanda.get(jenis,("",*cadangan));o=s.di_jalan(jenis,size,s.mekar(V(x,z)),kota,lebar,180);T[kunci]=o
            if nm and o["jauh"]<26:s.nama_tempat[kunci]=nm
        nyata("Masjid","masjid",(12,11),d(-83,13),None)
        nyata("Pasar Desa","pasar",(17,9),k(38,38),None)
        nyata("Mal Sukaraja","mal",(30,17),k(83,37),True,6.5)
        T["Agen Ekspedisi"]=s.di_jalan("agen",(9,8),k(33,-5),True,5)
        T["Bengkel"]=s.di_jalan("bengkel",(10,8),k(35,-36),True,5)
        s.petak=s.lahan("petak",(20.4,5.6),d(-90,6),0,1.0,110,putar=(0,))
        T["Embung"]=s.lahan("embung",(17,12),d(-31,-46),0,1.6,110,pintu=True)
        s.F=s.lahan("lapangan",(22,12),d(-39,-20),5,.8,110,putar=(0,90,45,-45))
        for n,z,q in(("Sekolah",(17,7),(-51,-45)),("Balai Desa",(11,7),(-57,-7)),("Warungku",(7.4,6),(-55,28)),("Rumah",(8,7),(-28,20)),
                     ("Warung Makan",(9,6.6),(-31,44)),("Penggilingan",(9.6,7),(-84,-41)),("Kandang",(9,4),(-97,-22))):
            T[n]=s.di_jalan(n,z,d(*q),False)
        s.H=[s.di_jalan("rumah",z,d(*q),False) for z,q in(((8.4,7),(-47,12)),((8,6.6),(-25,-6)),((8.6,6.8),(-43,-7)))]
        s.C=s.lahan("voli",(12,7),d(-13,-38),-10,.8,110)
        s.Z=[]
        for i in range(2600):
            if len(s.Z)==12:break
            kecil=1 if i<900 else .8
            at=V(s.b-s.sisi*s.rng.uniform(14,W-10),s.rng.uniform(-84,84));z=(s.rng.uniform(11,21)*kecil,s.rng.uniform(8,15)*kecil);y=s.rng.uniform(-14,14)
            if s.dalam(at)>-W*.35 and i<700:continue
            if s.bebas(at,y,z,1.0,1.5,False,(139,91)):s.Z.append(s.taruh("sawah",at,y,z,False))
        if len(s.Z)<6:raise ValueError("sawah")
        s.gerbang()
    def gerbang(s):
        """letak gapura di jalan raya: dekat batas kota, jauh dari simpang dan jembatan"""
        p=contoh(s.J[0]["P"],.5);L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(s.J[0]["P"],axis=0),axis=1))]
        D=np.min([jarak(p,j["P"])-j["w"]/2 for j in s.J[1:]],0);air=s.ambil(s.DS,p);best=None
        for i,q in enumerate(p):
            x=i/(len(p)-1)*L[-1]
            if x<12 or x>L[-1]-5 or D[i]<5.2 or air[i]<SUNGAI+4.5 or abs(q[0])>112 or abs(q[1])>62 or s.dalam(q)>-5:continue
            n=abs(s.dalam(q)+8)
            if best is None or n<best[0]:best=(n,x)
        if not best:raise ValueError("gapura")
        s.gapura=best[1]
    def data(s):
        t=lambda p:[round(float(p[0]),2),round(float(p[1]),2)]
        o=lambda e:dict(at=t(e["at"]),yaw=round((e["yaw"]+180)%360-180,1),size=[round(float(x),2) for x in e["size"]])
        T={n:o(e) for n,e in s.T.items()};T["Alun-alun"]=dict(at=t(s.taman["at"]),yaw=0.0,size=[3.4,3.4])
        kiri=t(s.petak["at"]);kiri[0]=round(kiri[0]-8.2,2)
        # jalan yang dilewati kendaraan: dua jalan besar lalu jalan kota terpanjang
        ramai=sorted((i for i,j in enumerate(s.J) if i>1 and j["w"]>=5.5),key=lambda i:-s.J[i]["L"]*(1.3 if s.J[i]["kota"] else 1))[:5]
        return dict(batas=s.b,sisi=s.sisi,gapura=round(s.gapura,1),ramai=ramai,nama=s.nama_tempat,
            jalan=[dict(peran=j["peran"],nama=j["nama"] if j["nama"].startswith(("Jalan ","Gang ")) else "Jalan "+j["nama"],w=j["w"],side=j["side"],kind=j["kind"],pts=[t(p) for p in j["pts"]]) for j in s.J],
            rel=[t(p) for p in s.rel],sungai=[t(p) for p in s.S_kendali()],tempat=T,rumah=[o(h) for h in s.H],lapangan=o(s.F),voli=o(s.C),
            taman=o(s.taman),sawah=[o(z) for z in s.Z],petak=kiri)
    def S_kendali(s): return s.kendali(s.S)
def arah(yaw):
    r=math.radians(yaw);return V(math.sin(r),math.cos(r))
def titik(at,yaw,size):
    f=arah(yaw);r=V(f[1],-f[0]);nx_,ny=max(3,int(size[0]/2)+1),max(3,int(size[1]/2)+1)
    u=np.linspace(-.5,.5,nx_);w=np.linspace(-.5,.5,ny)
    return np.array([at+r*size[0]*i+f*size[1]*j for i in u for j in w])
def gambar(d):
    from PIL import Image,ImageDraw
    K=4;im=Image.new("RGB",(288*K,192*K),"#7da65a");g=ImageDraw.Draw(im);q=lambda p:((p[0]+144)*K,(p[1]+96)*K)
    b=d["batas"];g.rectangle([q((b,-96)),q((144,96))] if d["sisi"]>0 else [q((-144,-96)),q((b,96))],fill="#b5b3a6")
    def rek(o,w):
        f=arah(o["yaw"]);r=V(f[1],-f[0]);a=V(*o["at"]);z=o["size"]
        g.polygon([q(a+r*z[0]/2*i+f*z[1]/2*j) for i,j in((1,1),(1,-1),(-1,-1),(-1,1))],fill=w)
    P=lambda p:halus([V(*x) for x in p])
    g.line([q(p) for p in P(d["sungai"])],fill="#3f87b5",width=8*K);rek(d["taman"],"#5c9a4a")
    for z in d["sawah"]:rek(z,"#c3cf5a")
    rek(d["lapangan"],"#93c46a");rek(d["voli"],"#b58a58");x,y=d["petak"];g.rectangle([q((x-2,y-2.8)),q((x+18.4,y+2.8))],fill="#e0b030")
    for j in d["jalan"][::-1]:
        if j["side"]:g.line([q(p) for p in P(j["pts"])],fill="#dcd8cc",width=int((j["w"]+2*j["side"])*K))
    for n,j in reversed(list(enumerate(d["jalan"]))):g.line([q(p) for p in P(j["pts"])],fill="#a03030" if n<2 else {"asphalt":"#444","dirt":"#9a7448","paving":"#a89a92"}[j["kind"]],width=int(j["w"]*K))
    if d["rel"]:g.line([q(p) for p in P(d["rel"])],fill="#222",width=34)
    for j in d["jalan"]:
        p=P(j["pts"]);p=[x for x in p if abs(x[0])<120 and abs(x[1])<70] or p;x,y=q(p[len(p)//2]);g.text((x-25,y-5),j["nama"].replace("Jalan ",""),fill="#ffe")
    for o in d["rumah"]:rek(o,"#cf7f5a")
    for n,o in d["tempat"].items():rek(o,"#c33");g.text(q(o["at"]),d["nama"].get(n,n),fill="#006")
    L=0;p=P(d["jalan"][0]["pts"])
    for a,b in zip(p[:-1],p[1:]):
        e=np.linalg.norm(b-a)
        if L<=d["gapura"]<L+e:x,y=q(a);g.ellipse([x-9,y-9,x+9,y+9],outline="#f0f",width=4)
        L+=e
    g.rectangle([q((-126,-74)),q((126,74))],outline="yellow");return im
def buat(nama):
    sumber=json.load(open(os.path.join(AKAR,"tools/peta",nama+".json")));k=Kota(nama,sumber);gagal={}
    for coba in range(40):
        k.rng=np.random.default_rng(coba+100)
        try:k.tempat();return nama,k.data(),coba,gagal
        except ValueError as e:gagal[str(e)]=gagal.get(str(e),0)+1
    return nama,None,coba,gagal
if __name__=="__main__":
    from concurrent.futures import ProcessPoolExecutor
    arg=sys.argv[1:];folder=None
    if "--gambar" in arg:i=arg.index("--gambar");folder=arg[i+1];del arg[i:i+2];os.makedirs(folder,exist_ok=True)
    with ProcessPoolExecutor() as ex:
        for nama,d,coba,gagal in ex.map(buat,arg or list(KOTA)):
            if not d:print(nama,"GAGAL",gagal);continue
            json.dump(d,open(os.path.join(AKAR,"data/kota/%s.json"%nama),"w"),separators=(",",":"),ensure_ascii=False)
            if folder:gambar(d).save(os.path.join(folder,nama+".png"))
            print(nama,"jalan",len(d["jalan"]),"percobaan",coba,gagal,"sawah",len(d["sawah"]),"taman",d["taman"]["size"],"raya",d["jalan"][0]["nama"],d["nama"])
