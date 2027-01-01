"""Jaringan jalan besar dari tools/peta/<id>.json: garis jalan nyata digabung, dirangkai, lalu dirapikan.
   Dipakai tools/rancang_kota.py. Butuh numpy, networkx, Pillow, scipy, scikit-image."""
import json,math,sys
import numpy as np, networkx as nx
from PIL import Image,ImageDraw
from scipy import ndimage as nd
from scipy.spatial import cKDTree
from skimage.morphology import skeletonize,remove_small_holes
K=4;X0,Y0=165,115
def panjang(p): return float(np.linalg.norm(np.diff(p,axis=0),axis=1).sum())
def contoh(p,jarak=1.0):
    p=np.asarray(p,float);L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]
    if L[-1]<1e-6:return p[:1]
    s=np.linspace(0,L[-1],max(2,int(round(L[-1]/jarak))+1));return np.c_[np.interp(s,L,p[:,0]),np.interp(s,L,p[:,1])]
def lunak(p,k):
    """haluskan, ujung tetap"""
    if len(p)<4:return p
    t=np.linspace(0,1,len(p))[:,None];garis=p[0]*(1-t)+p[-1]*t
    d=p-garis;d=np.r_[-d[:0:-1],d,-d[-2::-1]];d=nd.gaussian_filter1d(d,k,axis=0)[len(p)-1:2*len(p)-1]
    return garis+d
def jarak_seg(P,path):
    a,b=path[:-1],path[1:];d=b-a
    t=np.clip(((P[:,None]-a)*d).sum(2)/np.maximum((d*d).sum(1),1e-9),0,1)
    v=P[:,None]-a-d*t[...,None];D=np.linalg.norm(v,axis=2);i=D.argmin(1);r=np.arange(len(P))
    return D[r,i],(d[i,0]*v[r,i,1]-d[i,1]*v[r,i,0]),(a+d*t[...,None].reshape(len(P),len(a),1)[:, :, :])[r,i]
def telusur(S):
    """kerangka piksel -> graf"""
    ys,xs=np.nonzero(S);idx={(x,y):i for i,(x,y) in enumerate(zip(xs,ys))}
    tet={p:[(p[0]+a,p[1]+b) for a in(-1,0,1) for b in(-1,0,1) if(a or b) and (p[0]+a,p[1]+b) in idx] for p in idx}
    # buang hubungan diagonal yang sudah lewat tetangga lurus
    for p,ts in tet.items():
        tet[p]=[t for t in ts if t[0]==p[0] or t[1]==p[1] or ((t[0],p[1]) not in idx and (p[0],t[1]) not in idx)]
    simpul={p for p,t in tet.items() if len(t)!=2};G=nx.MultiGraph();sudah=set()
    for p in simpul:
        G.add_node(p)
        for t in tet[p]:
            if (p,t) in sudah:continue
            jl=[p,t]
            while jl[-1] not in simpul:
                n=[u for u in tet[jl[-1]] if u!=jl[-2]]
                if not n:break
                jl.append(n[0])
            sudah.add((jl[-1],jl[-2]));sudah.add((p,t))
            G.add_edge(p,jl[-1],pts=jl)
    return G
m=lambda p:np.array([p[0]/K-X0,p[1]/K-Y0])
class Jaring:
    def __init__(s,d,sungai):
        s.d,s.S=d,sungai;s.E=[];s.utama();s.rapikan();s.beri_nama()
    def raster(s,maks):
        im=Image.new("L",(2*X0*K,2*Y0*K));g=ImageDraw.Draw(im)
        for kl,nm,pts,link in s.d["jalan"]:
            if kl<=maks and kl>0:
                q=[((x+X0)*K,(y+Y0)*K) for x,y in pts];g.line(q,fill=255,width=int(7*K),joint="curve")
                for x,y in q:g.ellipse([x-3.5*K,y-3.5*K,x+3.5*K,y+3.5*K],fill=255)
        M=np.array(im)>0
        return remove_small_holes(M,max_size=int(90*K*K))
    def utama(s):
        G=telusur(skeletonize(s.raster(3)));H=nx.MultiGraph();n={}
        for p in G:n[p]=len(n);H.add_node(n[p],at=m(p))
        for a,b,e in G.edges(data=True):
            P=np.array([m(p) for p in e["pts"]])
            if np.linalg.norm(P[0]-H.nodes[n[a]]["at"])>1e-6:P=P[::-1]
            H.add_edge(n[a],n[b],pts=P)
        s.G=H
    def rapikan(s):
        G=s.G
        dalam=lambda p:abs(p[0])<150 and abs(p[1])<100
        def pangkas(batas):
            while True:
                b=[(a,c,k) for a,c,k,e in G.edges(keys=True,data=True) if (G.degree(a)==1 or G.degree(c)==1) and panjang(e["pts"])<batas and dalam(G.nodes[a if G.degree(a)==1 else c]["at"])]
                if not b:break
                G.remove_edges_from(b[:1]);s.satukan()
        s.satukan();pangkas(7);s.gabung(9);pangkas(13);s.gabung(9)
        G.remove_nodes_from([v for v in list(G) if G.degree(v)==0])
    def satukan(s):
        """hapus simpul berderajat 2"""
        G=s.G
        for v in list(G):
            if G.degree(v)==0:G.remove_node(v);continue
            if G.degree(v)!=2:continue
            ed=list(G.edges(v,keys=True,data=True))
            if len(ed)!=2:continue
            (_,a,k1,e1),(_,b,k2,e2)=ed
            if a==v or b==v:continue
            at=G.nodes[v]["at"];P,Q=e1["pts"],e2["pts"]
            if np.linalg.norm(P[-1]-at)>np.linalg.norm(P[0]-at):P=P[::-1]
            if np.linalg.norm(Q[0]-at)>np.linalg.norm(Q[-1]-at):Q=Q[::-1]
            at_={k:w for k,w in e1.items() if k!="pts"}
            G.remove_node(v);G.add_edge(a,b,pts=np.r_[P,Q[1:]],**at_)
    def gabung(s,r):
        """simpang berdekatan jadi satu"""
        G=s.G
        while True:
            b=[(panjang(e["pts"]),a,c,k) for a,c,k,e in G.edges(keys=True,data=True) if a!=c and panjang(e["pts"])<r and G.degree(a)>2 and G.degree(c)>2]
            if not b:break
            _,a,c,k=min(b,key=lambda t:t[0]);G.remove_edge(a,c,k)
            at=(G.nodes[a]["at"]*G.degree(a)+G.nodes[c]["at"]*G.degree(c))/(G.degree(a)+G.degree(c))
            G.nodes[a]["at"]=at
            for _,t,k2,e in list(G.edges(c,keys=True,data=True)):
                G.add_edge(a,a if t==c else t,**e)
            G.remove_node(c)
            for _,t,k2,e in list(G.edges(a,keys=True,data=True)):
                P=e["pts"]
                if t==a:
                    if panjang(P)<30:G.remove_edge(a,t,k2)
                    continue
                s.tarik(a,t,e)
            # sisi kembar yang berimpit
            s.kembar();s.satukan()
    def tarik(s,a,b,e):
        """tarik ujung garis ke simpulnya dengan peralihan halus"""
        P=contoh(e["pts"]);A,B=s.G.nodes[a]["at"],s.G.nodes[b]["at"]
        if np.linalg.norm(P[0]-A)+np.linalg.norm(P[-1]-B)>np.linalg.norm(P[0]-B)+np.linalg.norm(P[-1]-A):P=P[::-1]
        L=np.arange(len(P),dtype=float);R=14.0
        P=P+(A-P[0])*np.clip(1-L/R,0,1)[:,None]**2*1.0;P[0]=A
        P=P+(B-P[-1])*np.clip(1-L[::-1]/R,0,1)[:,None]**2;P[-1]=B;e["pts"]=P
    def kembar(s):
        G=s.G
        for a,b in {(a,b) for a,b in G.edges()}:
            if a==b or not G.has_edge(a,b):continue
            ks=list(G[a][b])
            while len(ks)>1:
                k1,k2=ks[0],ks[1];P,Q=G[a][b][k1]["pts"],G[a][b][k2]["pts"]
                if jarak_seg(contoh(P),np.asarray(Q))[0].max()<9 or panjang(P)+panjang(Q)<26:
                    G.remove_edge(a,b,k1 if panjang(P)>panjang(Q) else k2)
                    ks=list(G[a][b])
                else:break
    def beri_nama(s):
        pts=[];info=[]
        for kl,nm,p,link in s.d["jalan"]:
            if kl==0 or link:continue
            q=contoh(p);pts.append(q);info+=[(kl,nm)]*len(q)
        T=cKDTree(np.concatenate(pts))
        for a,b,e in s.G.edges(data=True):
            s.tarik(a,b,e);P=contoh(e["pts"],2.0);P=P[2:-2] if len(P)>8 else P
            suara={};kelas={}
            for w in T.query_ball_point(P,5.5):
                W=[info[i] for i in w if info[i][0]<=3] or [info[i] for i in w]
                for kl in {k for k,_ in W}:kelas[kl]=kelas.get(kl,0)+1
                for nm in {n for _,n in W if n}:suara[nm]=suara.get(nm,0)+1
            e["nama"]=max(suara,key=suara.get) if suara else ""
            e["kelas"]=max(kelas,key=lambda k:(kelas[k]+(.1*(5-k)))) if kelas else 4
    def garis(s): return [(e["kelas"],e["nama"],e["pts"]) for _,_,e in s.G.edges(data=True)]
def sungai(p):
    return lunak(contoh(p),4.0)
