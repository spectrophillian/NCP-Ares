#!/usr/bin/env python3
"""Works out how the blade is turned in the hand along the sword forms, and how high the elbow rides.

A key pose in scripts/actors/form_jian.gd / form_dao.gd says where the wrist is and which way the blade points. How far
the blade is rolled about its own length, how the hilt slants in the fist and where the elbow goes are found here: the
easiest path for a real arm (forearm turn, wrist bend, elbow clear of head and trunk) on which the edge leads the cut,
all the way round the loop. Run it after changing a pose; `write` puts the result into the forms. Run twice: moving the
elbow shifts the forearm a little.

    python3 tools/form_rolls.py [jian|dao] [write]
"""
import json, os, re, subprocess, sys, tempfile
import numpy as np
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); P=ROOT+'/scripts/actors/'
with tempfile.TemporaryDirectory() as d:
    subprocess.run(['godot','--headless','--path',ROOT,'-s','tools/form_dump.gd','--','mc_fighter',d+'/forms.json'],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,timeout=120)
    D=json.load(open(d+'/forms.json'))
WRITE='write' in sys.argv; names=['jian','dao']
unit=lambda v: v/np.maximum(1e-9,np.linalg.norm(v,axis=-1,keepdims=True))
def rodr(v,ax,a):
    c,s=np.cos(a)[...,None],np.sin(a)[...,None]; return v*c+np.cross(ax,v)*s+ax*(v*ax).sum(-1,keepdims=True)*(1-c)
groups=[];i=0
for f in range(2):
    g=[]
    while i<len(D) and not D[i]['opening']: g.append(D[i]); i+=1
    while i<len(D) and D[i]['opening']: i+=1
    groups.append(g)
for f,g in enumerate(groups):
    if any(a in names for a in sys.argv) and names[f] not in sys.argv: continue
    src=open(P+f'form_{names[f]}.gd').read(); LOOP=float(re.search(r'const LOOP := ([\d.]+)',src)[1]); LAG=float(re.search(r'const LEAD := Vector4\(([^)]*)\)',src)[1].split(',')[2])
    fr=sorted([e for e in g if e['past']<=1e-6],key=lambda e:e['clock']); T=np.array([e['clock'] for e in fr]); keep=np.r_[True,np.diff(T)>1e-4]; fr=[e for e,k in zip(fr,keep) if k and e['clock']<LOOP-1e-4]; T=np.array([e['clock'] for e in fr]); n=len(T)
    A=lambda k: np.array([e[k] for e in fr])
    d=unit(A('way')); arm=A('right'); sh,el0,w=arm[:,0],arm[:,1],arm[:,2]; mid=A('mid'); head=A('head'); hip=A('hip'); ches=A('chest')
    curw=np.array([0.0]*n)
    ax=unit(w-sh)
    # undo any elbow turn already in the keys
    ks=re.findall(r'(?m)^\t\[([\d.]+), -?[\d.]+, Vector3\([^)]*\), Vector4\([^)]*\), Vector4\(([^)]*)\)',src)
    kt=np.array([float(k[0]) for k in ks]); ksw=np.array([float(k[1].split(',')[3]) for k in ks]); curw=np.interp(T,np.r_[kt-LOOP,kt,kt+LOOP],np.r_[ksw,ksw,ksw])
    e0=sh+rodr(el0-sh,ax,np.radians(curw))
    wf=w.copy(); wf[:,0]+=mid[:,0]; wf[:,2]+=mid[:,1]; p=wf+d*0.6
    m=re.search(r'const TRAVEL := Vector3\(([^)]*)\)',src)[1].split(','); trav=np.array([float(x) for x in m])*0.0098
    pp=np.vstack([p[-3:]-trav,p,p[:3]+trav]); tt=np.r_[T[-3:]-LOOP,T,T[:3]+LOOP]
    v=(pp[4:-2]-pp[2:-4])/(tt[4:-2]-tt[2:-4])[:,None]; v=v-(v*d).sum(1,keepdims=True)*d; sp=np.linalg.norm(v,axis=1); vh=unit(v)
    R=3; idx=np.tile(np.arange(n),R); N=len(idx)
    U=np.zeros((N,3)); u=unit(np.cross(d[0],[0.3,0.9,0.2]))
    for k in range(N):
        dd=d[idx[k]]; u=unit(u-(u@dd)*dd); U[k]=u
    M=60; ph=np.arange(M)*2*np.pi/M; SW=np.arange(-110,101,15.); GR=np.array([20,30,40,50,62.])
    C=np.zeros((N,len(SW),len(GR),M)); I={}
    for si,sw in enumerate(SW):
        el=sh+rodr(e0-sh,ax,-np.radians(np.full(n,sw))); a=unit(el-sh); b=unit(w-el); nn=unit(np.cross(a,b)); tb=np.cross(nn,b)
        # the elbow and the forearm keep out of the head and the trunk
        pen=np.zeros(n)
        for q in (el,(el+w)/2,w):
            pen+=np.maximum(0,0.15-np.linalg.norm(q-head,axis=1))/0.05
            sax=unit(ches-hip); s=np.clip(((q-hip)*sax).sum(1),0,0.62); pen+=np.maximum(0,0.15-np.linalg.norm(q-hip-sax*s[:,None],axis=1))/0.05
        high=np.maximum(0,(el[:,1]-sh[:,1])-0.12)/0.1
        for gi,gr in enumerate(np.radians(GR)):
            dk=d[idx]; V=np.cross(dk,U); e=np.cos(ph)[None,:,None]*U[:,None]+np.sin(ph)[None,:,None]*V[:,None]
            X=np.cos(gr)*dk[:,None]-np.sin(gr)*e; Y=np.sin(gr)*dk[:,None]+np.cos(gr)*e; Z=np.cross(np.broadcast_to(dk[:,None],e.shape),e)
            B=b[idx][:,None]; TT=tb[idx][:,None]; NZ=np.cross(TT,B)
            m00=(X*TT).sum(-1); m11=(Y*B).sum(-1); m22=(Z*NZ).sum(-1); m02=(Z*TT).sum(-1); m20=(X*NZ).sum(-1)
            turn=np.degrees(2*np.arctan2(m02-m20,1+m00+m11+m22)); turn=(turn+180)%360-180
            dev=np.degrees(np.arcsin(np.clip((X*B).sum(-1),-1,1))); flex=np.degrees(np.arcsin(np.clip((Z*B).sum(-1),-1,1))); bend=np.degrees(np.arccos(np.clip(m11,-1,1)))
            al=(e*vh[idx][:,None]).sum(-1); mis=(1-al**2) if names[f]=='jian' else (1-al)/2; fast=np.clip(sp[idx]/9.0,0,1)[:,None]**2
            c=(np.abs(turn)/80)**4+(np.maximum(np.abs(turn)-110,0)/6)**2+(np.maximum(dev-20,0)/20)**2+(np.maximum(-dev-15,0)/18)**2+(np.abs(flex)/45)**4+(np.maximum(bend-60,0)/12)**2+fast*mis*4.0+((GR[gi]-50)/30)**2*0.3
            C[:,si,gi]=c+((sw/75)**2*0.35+pen[idx]+0.4*high[idx])[:,None]; I[si,gi]=(turn,dev,flex,bend,al)
    shp=C.shape[1:]; st=C[0].copy(); BK=[]
    dphi=(np.arange(M)[:,None]-np.arange(M)[None]+M//2)%M-M//2; cr=(dphi*360/M/14.0)**2*0.5
    cs=((SW[:,None]-SW[None])/12.0)**2*0.9; cg=((GR[:,None]-GR[None])/12.0)**2*0.25
    for k in range(1,N):
        q=st[:,:,None,:]+cr[None,None]; jr=q.argmin(-1); s1=q.min(-1)
        q=s1[None]+cs[:,:,None,None]; js=q.argmin(1); s2=q.min(1)
        q=s2[:,None]+cg[None,:,:,None]; jg=q.argmin(2); s3=q.min(2)
        st=s3+C[k]; BK.append((jr,js,jg))
    s=np.unravel_index(st.argmin(),shp); path=[s]
    for jr,js,jg in reversed(BK):
        a,gg,r=path[-1]; g2=jg[a,gg,r]; a2=js[a,g2,r]; r2=jr[a2,g2,r]; path.append((a2,g2,r2))
    path=path[::-1]; face=np.radians(A('face')); out=[]
    for k in range(n,2*n):
        a,gg,r=path[k]; e=np.cos(ph[r])*U[k]+np.sin(ph[r])*np.cross(d[idx[k]],U[k]); j=k-n; cy,sy=np.cos(-face[j]),np.sin(-face[j]); rot=lambda q:np.array([cy*q[0]+sy*q[2],q[1],-sy*q[0]+cy*q[2]])
        out.append((T[j],rot(d[j]),rot(e),SW[a],GR[gg],*[I[a,gg][z][k,r] for z in range(5)],sp[j]))
    sm=lambda x: np.convolve(np.r_[x[-4:],x,x[:4]],np.array([1,2,3,4,5,4,3,2,1])/25,'valid')
    swv=sm(np.array([o[3] for o in out])); grv=sm(np.array([o[4] for o in out])); TT=np.array([o[0] for o in out])
    print(f'== {names[f]}  worst: turn {max(abs(o[5]) for o in out):.0f} dev {max(o[6] for o in out):.0f}/{min(o[6] for o in out):.0f} flex {max(abs(o[7]) for o in out):.0f} bend {max(o[8] for o in out):.0f}  top speed {max(o[10] for o in out):.0f} m/s')
    new=src; shift=0
    for m_ in re.finditer(r'(?m)^\t\[([\d.]+), -?[\d.]+, Vector3\([^)]*\), Vector4\([^)]*\), (Vector4\(([^)]*)\), Vector4\(([^)]*)\))',src):
        t=float(m_[1]); rt=[float(x) for x in m_[3].split(',')]; bl=[float(x) for x in m_[4].split(',')]
        k=np.abs((TT-(t+LAG)%LOOP+LOOP/2)%LOOP-LOOP/2).argmin(); k2=np.abs((TT-t+LOOP/2)%LOOP-LOOP/2).argmin(); o=out[k]
        y,el_=np.radians(bl[0]),np.radians(bl[1]); axx=np.array([np.cos(y),0,-np.sin(y)]); fw=np.array([np.sin(y)*np.cos(el_),np.sin(el_),np.cos(y)*np.cos(el_)]); ay=np.cross(fw,axx)
        r=np.degrees(np.arctan2(o[2]@axx,-(o[2]@ay)))
        print(f't {t:.3f} yaw {bl[0]:5.0f} el {bl[1]:4.0f} roll {r:5.0f} elbow {swv[k2]:4.0f} grip {grv[k]:3.0f} | turn {o[5]:4.0f} dev {o[6]:4.0f} flex {o[7]:4.0f} bend {o[8]:3.0f} | edge {o[9]:5.2f} v {o[10]:4.1f}')
        if WRITE:
            s2=f'Vector4({rt[0]:g}, {rt[1]:g}, {rt[2]:g}, {round(swv[k2])}), Vector4({bl[0]:g}, {bl[1]:g}, {round(r)}, {round(grv[k])})'
            new=new[:m_.start(2)+shift]+s2+new[m_.end(2)+shift:]; shift+=len(s2)-len(m_[2])
    if WRITE: open(P+f'form_{names[f]}.gd','w').write(new)
