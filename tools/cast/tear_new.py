# blender -b --factory-startup -P rig.py -- <id> ... : m4/<id>.glb -> rigged/nc_<id>.gltf on the game's skeleton, with cloth chains for robes, coats, capes and long hair
import bpy,sys,os,math,json,numpy as np,bmesh,heapq
from mathutils import Vector,Matrix
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree
W=os.path.expanduser('~/Projects/ncp-cast-work');GAME=os.path.expanduser('~/Projects/nine-cloud-peak');OUT=W+'/rigged';os.makedirs(OUT+'/tex',exist_ok=True);sys.path.insert(0,W+'/scripts')
import cast
FIX=json.load(open(W+'/rigfix.json')) if os.path.exists(W+'/rigfix.json') else {}     # per character: belt, hem, scale, tail (0 = hair stays with the body), nudge of single joints
def ss(a,b,t): t=np.clip((t-a)/(b-a),0,1);return t*t*(3-2*t)
def rot(a,b): return np.array(Vector(a).rotation_difference(Vector(b)).to_matrix())
def seg(P,a,b): t=np.clip(((P-a)@(b-a))/((b-a)@(b-a)+1e-12),0,1);return np.linalg.norm(P-(a+t[:,None]*(b-a)),axis=1),t
FING=('thumb','index','middle','ring','pinky')
def run(ID):
    fx=FIX.get(ID,{});H=np.load(W+f'/rig/{cast.CAST[ID][0]}.npz',allow_pickle=True);hn=[str(q) for q in H['names']];hi={q:i for i,q in enumerate(hn)};hv,hw,hh,ht=H['v'],H['w'],H['head'],H['tail'];J={q:hh[i].copy() for q,i in hi.items() if not q.startswith('cl_')};man=not cast.CAST[ID][0].endswith('_f')
    bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=W+f'/m4/{ID}.glb');o=[q for q in bpy.data.objects if q.type=='MESH'][0];IMG=[i for i in bpy.data.images if i.size[0]>0][0];mw=o.matrix_world.copy();o.parent=None;o.matrix_world=Matrix.Identity(4);o.data.transform(mw);me=o.data
    if me.has_custom_normals: bpy.context.view_layer.objects.active=o;bpy.ops.mesh.customdata_custom_splitnormals_clear()
    bm=bmesh.new();bm.from_mesh(me);bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-6);bm.to_mesh(me);bm.free();n=len(me.vertices);V=np.empty(n*3);me.vertices.foreach_get('co',V);V=V.reshape(-1,3)
    # ---- size: the middle of what reach, hand height and full height say
    lo=V[:,2].min();L_,R_=V[np.argmax(V[:,0])],V[np.argmin(V[:,0])];cx=(L_[0]+R_[0])/2;ht_=hv[np.argmax(hv[:,0])];sc=fx.get('scale') or float(np.median([ht_[0]/((L_[0]-R_[0])/2),ht_[2]/((L_[2]+R_[2])/2-lo),hv[:,2].max()/(V[:,2].max()-lo)]))
    T=lambda q:(q-np.array([cx,0,lo]))*sc
    V=T(V);hf=hv[(np.abs(hv[:,0])<.09)&(hv[:,2]>1.15)&(hv[:,2]<1.35),1];vf=V[(np.abs(V[:,0])<.09)&(V[:,2]>1.15)&(V[:,2]<1.35),1];dy=np.percentile(hf,3)-np.percentile(vf,3)
    hF=hv[(hv[:,2]<.06),1];vF=V[V[:,2]<.06,1];V[:,1]+=np.clip(.5*dy+.5*((hF.min()+hF.max())-(vF.min()+vF.max()))/2,-.25,.25);x,y,z=V.T;me.vertices.foreach_set('co',V.ravel());me.update()
    # ---- joints: the hero's, carried to this body's hands and feet
    rep={}
    for s,g in(('l',1),('r',-1)):
        sh=J['upperarm_'+s];tip0=hv[np.argmax(hv[:,0]*g)];tip=V[np.argmax(x*g)];R=rot(tip0-sh,tip-sh);k=np.linalg.norm(tip-sh)/np.linalg.norm(tip0-sh)
        arm_=['lowerarm_'+s,'hand_'+s]+[f'{f}_0{i}_{s}' for f in FING for i in(1,2,3)]
        for q in arm_: J[q]=sh+R@(J[q]-sh)*k
        for _ in range(3):       # the wrist sits in the middle of what is there
            w=J['hand_'+s];d=J['middle_01_'+s]-J['lowerarm_'+s];d/=np.linalg.norm(d);q=V-w;a=q@d;m=(np.abs(a)<.022)&(np.linalg.norm(q-a[:,None]*d,axis=1)<.065)
            hd=(np.abs(q@d-.07)<.02)&(np.linalg.norm(q-(q@d)[:,None]*d,axis=1)<.08)
            if hd.sum()>8:
                c=(V[hd].min(0)+V[hd].max(0))/2-(w+d*.07);c-=d*(c@d);c=np.clip(c,-.02,.02)
                for b in arm_[1:]: J[b]=J[b]+c
                J['lowerarm_'+s]=J['lowerarm_'+s]+c*.4
        fh=hv[(hv[:,2]<.07)&(hv[:,0]*g>0)];fv=V[(z<.07)&(x*g>0)]
        if len(fv)>10:
            c=((fv.min(0)+fv.max(0))-(fh.min(0)+fh.max(0)))/2;c[2]=0;c=np.clip(c,-.12,.12)
            for q in('foot_','ball_'): J[q+s]=J[q+s]+c
            J['calf_'+s]=J['calf_'+s]+c*.5;rep['foot_'+s]=np.round(c,3).tolist()
    for q,d in fx.get('nudge',{}).items():
        for s in(('_l','_r') if q+'_l' in J else ('',)): J[q+s]=J[q+s]+np.array(d)*([1,1,1] if s!='_r' else [-1,1,1])
    for q in'lr': J['ball_'+q][2]=J['foot_'+q][2]
    J['top']=np.array([0,J['Head'][1],1.85]);nxt={'pelvis':'spine_01','spine_01':'spine_02','spine_02':'spine_03','spine_03':'neck_01','neck_01':'Head','Head':'top'}
    for s in'lr': nxt.update({'clavicle_'+s:'upperarm_'+s,'upperarm_'+s:'lowerarm_'+s,'lowerarm_'+s:'hand_'+s,'hand_'+s:'middle_01_'+s,'thigh_'+s:'calf_'+s,'calf_'+s:'foot_'+s,'foot_'+s:'ball_'+s})
    for f in FING:
        for s in'lr':
            for i in(1,2): nxt[f'{f}_0{i}_{s}']=f'{f}_0{i+1}_{s}'
            a,b=J[f'{f}_02_{s}'],J[f'{f}_03_{s}'];J[f'{f}_04_{s}']=b+(b-a)*.8;nxt[f'{f}_03_{s}']=f'{f}_04_{s}'
    # ---- the hero's body, bent and stretched into these joints, lends its weights
    A={q:hh[hi[q]] for q in hi if q in J};A['top']=np.array([0,A['Head'][1],1.85])
    for f in FING:
        for s in'lr': a,b=A[f'{f}_02_{s}'],A[f'{f}_03_{s}'];A[f'{f}_04_{s}']=b+(b-a)*.8
    P=np.zeros_like(hv);tw=np.zeros(len(hv))
    for q,i in hi.items():
        if q.startswith('cl_'): continue
        w=hw[:,i]
        if not (w>0).any(): continue
        t=nxt.get(q);R=rot(A[t]-A[q],J[t]-J[q]) if t and np.linalg.norm(A[t]-A[q])>1e-6 else np.eye(3);k=np.linalg.norm(J[t]-J[q])/max(np.linalg.norm(A[t]-A[q]),1e-6) if t else 1.
        P+=w[:,None]*(J[q]+((hv-A[q])@R.T)*k);tw+=w
    body=np.nonzero(tw>.92)[0];P=P[body]/tw[body][:,None];BW=hw[body];names=[q for q in hn if not q.startswith('cl_')];col=[hi[q] for q in names];BW=BW[:,col];BW/=BW.sum(1)[:,None]
    kd=KDTree(len(P))
    for i,p in enumerate(P): kd.insert(p,i)
    kd.balance();W0=np.zeros((n,len(names)))
    for i in range(n):
        q=kd.find_n(V[i],6);d=np.array([e[2] for e in q]);w=1/(d+.004)**2;W0[i]=(BW[[e[1] for e in q]]*w[:,None]).sum(0)/w.sum()
    ix={q:i for i,q in enumerate(names)}
    # ---- which part is what
    ed=np.empty(len(me.edges)*2,int);me.edges.foreach_get('vertices',ed);ed=ed.reshape(-1,2);el=np.linalg.norm(V[ed[:,0]]-V[ed[:,1]],axis=1);adj=[[] for _ in range(n)]
    for (a,b),d in zip(ed,el): adj[a].append((b,d));adj[b].append((a,d))
    armd=np.minimum.reduce([seg(V,J[a+s],J[b+s])[0] for s in'lr' for a,b in(('upperarm_','lowerarm_'),('lowerarm_','hand_'),('hand_','middle_03_'))])
    ai=[ix[q] for q in names if q.split('_')[0] in('upperarm','lowerarm','hand')+FING];armw=W0[:,ai].sum(1);wx=np.minimum(np.abs(J['lowerarm_l'][0]),np.abs(J['lowerarm_r'][0]))
    BELT=fx.get('belt',float(J['pelvis'][2]+.05));cr=float(J['thigh_l'][2]-.10)
    def axis(s,zz):
        a,b,c=J['thigh_'+s],J['calf_'+s],J['foot_'+s];p,q=(a,b) if zz>b[2] else (b,c);t=(p[2]-zz)/(p[2]-q[2]);return p+(q-p)*t
    LR=([.0,.3,.42,.5,.6,.75,.95],[.13,.105,.118,.105,.10,.105,.115] if man else [.13,.095,.085,.085,.088,.098,.115]);AX={s:np.array([axis(s,q) for q in np.linspace(0,1.1,111)]) for s in'lr'}
    def ld_(s): zi=np.clip(z*100,0,110);i=np.floor(zi).astype(int);i2=np.minimum(i+1,110);c=AX[s][i]+(AX[s][i2]-AX[s][i])*(zi-i)[:,None];return np.hypot(x-c[:,0],y-c[:,1])/np.interp(z,*LR)
    ld=np.minimum(ld_('l'),ld_('r'));hand=((armd<.16)&(np.abs(x)>wx-.05)&(armw>.3))|(armw>.6)
    # a wide sleeve hanging beside the hip is arm, a pouch hanging beside the hand is not: below the armpit what is in doubt goes to the part that is nearer along the surface
    toarm=np.zeros(n,bool);tobody=np.zeros(n,bool);pit=z<min(J['upperarm_l'][2],J['upperarm_r'][2])-.16;sA=(hand&(armd<.07)&(np.abs(x)>wx-.03))|(pit&(np.abs(x)>.33)&(z>.75)&(armw>.2)&bool(fx.get('sleeve')));sB=pit&((np.abs(x)<.11)|((armw<.05)&((np.abs(x)<.2)|(not fx.get('sleeve')))))&~hand;G2=[]
    for sd_ in(sA|(hand&~pit),sB|(~hand&~pit)):
        g_=np.full(n,1e9);Q=[(0.,int(i)) for i in np.nonzero(sd_)[0]];g_[sd_]=0;heapq.heapify(Q)
        while Q:
            d,i=heapq.heappop(Q)
            if d>g_[i]: continue
            for j,w in adj[i]:
                if d+w<g_[j]: g_[j]=d+w;heapq.heappush(Q,(d+w,j))
        G2.append(g_)
    dbt=pit&~sA&~sB&(np.minimum(G2[0],G2[1])<1e8);toarm=dbt&~hand&(G2[0]<G2[1]*.8)&(np.abs(x)>.15);tobody=dbt&hand&(G2[1]<G2[0]*.8);hand=(hand|toarm)&~tobody
    hem=fx.get('hem');front=y<J['thigh_l'][1]+.15      # (a cape behind does not count)
    if hem is None:
        hem=BELT-.1;run_=0
        for q in np.arange(.12,BELT-.06,.02):
            m=(np.abs(z-q)<.018)&~hand&front;bad=((ld>1.75)|((np.abs(x)<.022)&(q<cr-.12))).sum()/max(m.sum(),1) if m.sum()<1 else (((ld>1.75)|((np.abs(x)<.022)&(q<cr-.12)))&m).sum()/m.sum()
            run_=run_+1 if bad>.10 else 0
            if run_>=2: hem=float(q-.03);break
    reg=np.full(n,'torso',object);low=(z<BELT)&~hand;reg[hand]='arm'
    me.calc_loop_triangles();bv=BVHTree.FromPolygons([tuple(p) for p in V],[tuple(t.vertices) for t in me.loop_triangles])
    G_=np.full(n,1e9);Q=[]
    for i in np.nonzero(z<.06)[0]: G_[i]=z[i];Q.append((float(z[i]),int(i)))
    heapq.heapify(Q)
    while Q:
        d,i=heapq.heappop(Q)
        if d>G_[i]: continue
        for j,w in adj[i]:
            if d+w<G_[j]: G_[j]=d+w;heapq.heappush(Q,(d+w,j))
    steep=G_/(z+.03)
    # certain ones first: what is below the hem is leg, what stands clear of the legs is cloth; the rest belongs to whichever is nearer along the surface
    seed=np.full(n,'',object);seed[low&(z<hem)&(ld<2.2)]='leg';seed[low&(z>=hem)&((ld>1.7)|((np.abs(x)<.03)&(z<cr-.05)))]='skirt';seed[(z>=BELT)&~hand]='torso';seed[hand]='arm'
    if hem>.40:   # a coat over trousers: all round the body, find the edge the coat ends at (from there the soles are a long way off along the surface); the outer layer above that edge is coat
        cov_=np.full(n,9.);cL=np.array([axis('l' if x[i]>0 else 'r',z[i]) for i in range(n)]);du=V-cL;du[:,2]=0;du/=np.maximum(np.linalg.norm(du,axis=1),1e-6)[:,None]
        for i in np.nonzero(low&(z>hem-.12))[0]:
            u=Vector(du[i]);h_=bv.ray_cast(Vector(V[i])+u*.003,u,.22);cov_[i]=h_[3]+.003 if h_[3] is not None else 9.
        outer=cov_>1;lining=(cov_<.016);NA=24;sec=((np.arctan2(y-J['pelvis'][1],x)+math.pi)/(2*math.pi)*NA).astype(int)%NA;hs=np.full(NA,np.nan);sure=low&outer&(z>=hem-.06)&(steep>1.42)
        for q in range(NA):
            k=sure&((sec==q)|(sec==(q+1)%NA)|(sec==(q-1)%NA))
            if k.sum()>=4: hs[q]=np.percentile(z[k],8)
        seed[low]=''
        if np.isfinite(hs).sum()>=5:
            ok_=np.nonzero(np.isfinite(hs))[0];hs=np.interp(np.arange(NA),np.concatenate([ok_-NA,ok_,ok_+NA]),np.tile(hs[ok_],3));hv_=hs[sec]
            seed[low&(z<hv_-.012)&(steep<1.42)]='leg';seed[low&(outer|lining)&(z>=hv_-.012)]='skirt';seed[low&sure]='skirt';seed[low&~outer&~lining&(ld<1.7)]='leg'
        else: seed[low&(steep<1.6)]='leg';hem=BELT
    for i in np.nonzero(low&(seed==''))[0]:      # inside, close to the bone and covered by something: a leg under a coat
        s='l' if x[i]>0 else 'r';c=axis(s,z[i]);d=V[i]-c;L=np.linalg.norm(d)
        if L<1e-5: continue
        u=Vector(d/L);h1=bv.ray_cast(Vector(c),u);h2=bv.ray_cast(Vector(V[i])+u*.006,u,.3)
        if ld[i]<1.25 and h1[3] is not None and h1[3]>L-.006 and h2[3] is not None and z[i]<cr+.02: seed[i]='leg'
        elif h1[3] is not None and h1[3]<L-.02 and ld[i]>.9: seed[i]='skirt'
    D=np.full(n,1e9);Lb=seed.copy();Q=[]
    for i in np.nonzero((seed!='')&(seed!='arm'))[0]: D[i]=0;Q.append((0.,int(i)))
    heapq.heapify(Q)
    while Q:
        d,i=heapq.heappop(Q)
        if d>D[i]: continue
        for j,w in adj[i]:
            if seed[j]=='' and d+w<D[j]: D[j]=d+w;Lb[j]=Lb[i];heapq.heappush(Q,(d+w,j))
    Lb[(Lb=='torso')&low&(hem>.40)&(ld<1.6)&(z<cr)]='leg';Lb[(Lb=='')|((Lb=='torso')&low)]='skirt' if hem<BELT-.15 else 'leg';reg[low]=Lb[low]
    for _ in range(5):
        new=reg.copy()
        for i in np.nonzero(low)[0]:
            q=[reg[j] for j,_ in adj[i] if reg[j] in('leg','skirt')]
            if q and max(q.count('leg'),q.count('skirt'))>.65*len(q): new[i]=max(set(q),key=q.count)
        reg=new
    # scraps: cloth that hangs together only below the hem, or in a tiny piece beside the leg, is torn trouser and goes with the leg
    seen=np.zeros(n,bool)
    for i0 in np.nonzero(reg=='skirt')[0]:
        if seen[i0]: continue
        seen[i0]=True;st=[int(i0)];cp=[]
        while st:
            i=st.pop();cp.append(i)
            for j,_ in adj[i]:
                if reg[j]=='skirt' and not seen[j]: seen[j]=True;st.append(j)
        cp=np.array(cp)
        if z[cp].max()<hem+.03 or (len(cp)<25 and z[cp].max()<hem+.12 and ld[cp].min()<1.7): reg[cp]='leg'
    # legs nobody saw are often half made: where rings of a leg have gaps, a plain trouser leg goes inside
    add=[]
    if hem<BELT-.15:
        for s_,g in(('l',1),('r',-1)):
            m=(reg=='leg')&(x*g>0);zz=np.arange(max(hem-.05,.16),cr-.02,.045);cov=[]
            for q in zz:
                c=axis(s_,q);k=m&(np.abs(z-q)<.032);a_=np.arctan2(y[k]-c[1],x[k]-c[0]);cov.append(len(set(((a_+math.pi)/(2*math.pi)*10).astype(int)%10))/10)
            if len(zz) and min(cov)<.85: add.append((s_,zz,cov))
    if add:
        skirtcol=vc_=None;px_=np.empty(IMG.size[0]**2*4,np.float32);IMG.pixels.foreach_get(px_);px_=px_.reshape(IMG.size[0],-1,4)[...,:3];li=np.empty(len(me.loops),int);me.loops.foreach_get('vertex_index',li);uu=np.empty(len(me.loops)*2);me.uv_layers[0].data.foreach_get('uv',uu);uu=uu.reshape(-1,2);UV=np.zeros((n,2));UV[li]=uu;t_=np.clip((UV*IMG.size[0]).astype(int),0,IMG.size[0]-1);vc_=px_[t_[:,1],t_[:,0]];lum=vc_.mean(1)
        newV=[];newF=[];newU=[];S_=10
        for s_,zz,cov in add:
            g=1 if s_=='l' else -1;rings=np.concatenate([zz,[cr+.03]]);pool=np.nonzero((reg=='leg')&(x*g>0)&(np.abs(z-max(hem-.04,.2))<.07))[0];skin=len(pool)==0 or (np.median(vc_[pool],0)[0]>np.median(vc_[pool],0)[2]*1.35 and np.median(lum[pool])>.3)
            if hem<.45 and (skin or 'legs' in fx): pool=np.nonzero((reg=='skirt')&(z<hem+.4))[0]
            want=np.percentile(lum[pool],75 if fx.get('legs')=='light' else 35);fits=[]
            for q,cv in zip(zz,cov):
                c=axis(s_,q);k=(reg=='leg')&(x*g>0)&(np.abs(z-q)<.032)
                if cv>=.6: fits.append(np.percentile(np.hypot(x[k]-c[0],y[k]-c[1]),30)/np.interp(q,*LR))
            wide_=float(np.clip(np.median(fits) if fits else .9,.8,1.3))*.93;uvp=UV[pool[np.argsort(np.abs(lum[pool]-want))[:max(1,len(pool)//10)]]];uvp=uvp[len(uvp)//2];b0=len(newV)
            for q,cv in zip(rings,list(cov)+[0]):
                c=axis(s_,q);rad=np.interp(q,*LR)*wide_;k=(reg=='leg')&(x*g>0)&(np.abs(z-q)<.032)
                if hem>=.45 and cv>=.3 and k.sum()>4: rad=min(rad,np.percentile(np.hypot(x[k]-c[0],y[k]-c[1]),12)*.92)      # inside the trousers that are there
                for a_ in range(S_): newV.append((c[0]+math.cos(a_*2*math.pi/S_)*rad,c[1]+math.sin(a_*2*math.pi/S_)*rad,q));newU.append(uvp)
            for i in range(len(rings)-1):
                for a_ in range(S_): p0=n+b0+i*S_+a_;p1=n+b0+i*S_+(a_+1)%S_;newF.append((p0,p1,p1+S_,p0+S_))
        nv=np.array(newV);bm=bmesh.new();bm.from_mesh(me)
        if hem<.45:
            sd_=[1 if a_[0]=='l' else -1 for a_ in add];bm.verts.ensure_lookup_table();gone=[f for f in bm.faces if all(reg[v.index]=='leg' and z[v.index]>hem+.015 and any(x[v.index]*g>0 for g in sd_) for v in f.verts)];bmesh.ops.delete(bm,geom=gone,context='FACES_ONLY')
        ul=bm.loops.layers.uv.active;vs=[bm.verts.new(q) for q in newV];bm.verts.index_update();bm.verts.ensure_lookup_table()
        for f_ in newF:
            fc_=bm.faces.new([bm.verts[q] for q in f_])
            for lp in fc_.loops: lp[ul].uv=newU[lp.vert.index-n]
        bm.to_mesh(me);bm.free();me.update();V=np.concatenate([V,nv]);reg=np.concatenate([reg,np.full(len(nv),'leg',object)]);hand=np.concatenate([hand,np.zeros(len(nv),bool)]);toarm=np.concatenate([toarm,np.zeros(len(nv),bool)]);tobody=np.concatenate([tobody,np.zeros(len(nv),bool)]);armd=np.concatenate([armd,np.full(len(nv),9.)]);armw=np.concatenate([armw,np.zeros(len(nv))]);ex=np.zeros((len(nv),len(names)))
        for i in range(len(nv)): q=kd.find_n(nv[i],6);d=np.array([e[2] for e in q]);w=1/(d+.004)**2;ex[i]=(BW[[e[1] for e in q]]*w[:,None]).sum(0)/w.sum()
        W0=np.concatenate([W0,ex]);n=len(V);x,y,z=V.T;ed=np.empty(len(me.edges)*2,int);me.edges.foreach_get('vertices',ed);ed=ed.reshape(-1,2)
    # a cape or a long mane: what hangs clear behind the back
    back=lambda zz:np.interp(zz,[1.0,1.2,1.4,1.5,1.6,1.7,1.85],[.17,.17,.17,.16,.14,.135,.12])
    zb_=np.arange(1.0,1.5,.03);own=[]
    for q in zb_: k=(np.abs(z-q)<.03)&(np.abs(x)>.13)&(np.abs(x)<.2)&~hand&(armw<.4);own.append(np.percentile(y[k],90)+.045 if k.sum()>4 else -9.)
    own_=np.where(z<1.5,np.interp(z,zb_,own),-9.);hair=(z>1.0)&(y>np.maximum(back(z)+J['spine_03'][1],own_))&(np.abs(x)<.2)&~hand;tail=fx.get('tail');cape=False
    if tail is None:
        hz=z[hair];tail=bool(hair.sum()>40 and (hz>1.55).sum()>8 and (hz<1.46).sum()>20);wide=np.ptp(x[hair&(z<1.4)]) if (hair&(z<1.4)).sum()>5 else 0;cape=wide>.36
        if cape: tail=False
    if tail: reg[hair&(z>=BELT)]='hair'
    # ---- the skeleton
    bpy.ops.import_scene.gltf(filepath=GAME+'/assets/chars/mh/hero_m.gltf');arm=[a for a in bpy.data.objects if a.type=='ARMATURE'][0]
    for q in list(bpy.data.objects):
        if q not in(o,arm): bpy.data.objects.remove(q,do_unlink=True)
    bpy.ops.object.select_all(action='DESELECT');bpy.context.view_layer.objects.active=arm;arm.select_set(True);arm.parent=None;bpy.ops.object.transform_apply(location=True,rotation=True,scale=True);bpy.ops.object.mode_set(mode='EDIT');eb=arm.data.edit_bones
    for b in list(eb):
        if b.name.startswith('cl_'): eb.remove(b)
        else: b.use_connect=False
    for a,t in nxt.items(): eb[a].head=Vector(J[a]);eb[a].tail=Vector(J[t])
    for s in'lr': b=eb['ball_'+s];b.head=Vector(J['ball_'+s]);b.tail=b.head+Vector((*(J['ball_'+s]-J['foot_'+s])[:2],0))*.6
    eb['root'].head=(0,0,0);eb['root'].tail=(0,0,.3)
    def chain(name,parent,pts):
        p=eb[parent]
        for i in range(len(pts)-1): b=eb.new(f'{name}_{i}');b.head=Vector(pts[i]);b.tail=Vector(pts[i+1]);b.parent=p;p=b
        b=eb.new(f'{name}_tip');b.head=Vector(pts[-1]);b.tail=Vector(pts[-1])+(Vector(pts[-1])-Vector(pts[-2]))*.2;b.parent=p;return np.array(pts,float)
    NS=12;c0=J['pelvis'][:2];ang=np.arctan2(y-c0[1],x-c0[0]);rr=np.hypot(x-c0[0],y-c0[1]);sk=[];m=reg=='skirt';cloth=m.sum()>60 and hem<BELT-.12;zl=max(hem,float(np.percentile(z[m],2)) if m.any() else hem);zs=np.linspace(BELT-.01,zl+.02,5)
    if cloth:
        for i in range(NS):
            a=-math.pi+2*math.pi*i/NS;pts=[]
            for j,zz in enumerate(zs):
                w=((reg=='skirt')|((reg=='torso')&(j==0)))&(np.abs(z-zz)<.06)&(np.abs((ang-a+math.pi)%(2*math.pi)-math.pi)<.3);r=np.percentile(rr[w],70) if w.sum()>3 else (math.hypot(pts[-1][0]-c0[0],pts[-1][1]-c0[1])*1.06 if pts else .15);pts.append((c0[0]+math.cos(a)*r,c0[1]+math.sin(a)*r,zz))
            sk.append(chain(f'cl_skirt{i}','pelvis',pts))
    hc=None
    if tail:
        w=reg=='hair';zb=float(np.percentile(z[w],3));zt=float(min(z[w].max(),1.80));pts=[]
        for zz in np.linspace(zt,zb,5): q=w&(np.abs(z-zz)<.05);pts.append((float(np.median(x[q])),float(np.median(y[q])),zz) if q.sum()>3 else (pts[-1][0],pts[-1][1],zz) if pts else (0,.1,zz))
        hc=chain('cl_hair0','Head',pts)
    bpy.ops.object.mode_set(mode='OBJECT')
    # ---- weights
    nm=[b.name for b in arm.data.bones];jx={a:i for i,a in enumerate(nm)};Wt=np.zeros((n,len(nm)))
    for q,i in ix.items(): Wt[:,jx[q]]+=W0[:,i]
    def move(m,frm,to,share):
        for f in frm: d=Wt[:,jx[f]]*share*m;Wt[:,jx[f]]-=d;Wt[:,jx[to]]+=d
    ARMB=[q for q in nm if q.split('_')[0] in('lowerarm','hand')+FING]
    for s,g in(('l',1),('r',-1)):
        q='r' if s=='l' else 'l';m=(reg=='leg')&(x*g>0);side=ss(0,.04,x*g)
        for b in('thigh_','calf_','foot_','ball_'): move(m,[b+q],b+s,side)
        move(m,ARMB+['upperarm_l','upperarm_r'],'thigh_'+s,1.);dn=1-ss(J['thigh_'+s][2]-.20,J['thigh_'+s][2]-.04,z);move(m,['pelvis','spine_01','spine_02'],'thigh_'+s,dn)
        move(toarm&(x*g>0),['pelvis','spine_01','spine_02','spine_03','thigh_l','thigh_r','calf_l','calf_r'],'lowerarm_'+s,1.)
    move(tobody,ARMB+['upperarm_l','upperarm_r'],'pelvis',1.)
    lowt=(reg=='torso')&~hand;move(lowt,['thigh_l','thigh_r','calf_l','calf_r'],'pelvis',ss(BELT-.02,BELT+.05,z));move(lowt&(armd>.09)&(np.abs(x)<wx-.04),ARMB,'spine_02',1.)
    hd=(z>J['Head'][2]+.02)&(np.abs(x)<.35)&~hand;keep_=Wt[hd].copy();k=ss(J['Head'][2]+.02,J['Head'][2]+.09,z)[hd];Wt[hd]=keep_*(1-k[:,None]);Wt[hd,jx['Head']]+=k      # hats, horns and buns are part of the head
    if tail: Wt[reg=='hair']=0
    def chw(m,name,pts,base,kk,param):
        w0=ss(0,.7,param);Wt[m,jx[base]]+=((1-w0)*kk)[m];gq=np.clip(param-.5,0,len(pts)-2);i0=np.floor(gq).astype(int);fr=ss(0,1,gq-i0);i1=np.minimum(i0+1,len(pts)-2)
        for j in range(len(pts)-1): Wt[m,jx[f'{name}_{j}']]+=(w0*kk*((i0==j)*(1-fr)+(i1==j)*fr))[m]
    m=reg=='skirt'
    if cloth:
        Wt[m]=0;fa=(ang+math.pi)/(2*math.pi)*NS;par=np.interp(-z,-zs,np.arange(5))
        for i in range(NS): d=np.abs((fa-i+NS/2)%NS-NS/2);q=np.clip(1-d,0,1);chw(m&(q>0),f'cl_skirt{i}',sk[i],'pelvis',q,par)
    if hc is not None:
        best=np.full(n,1e9);pr=np.zeros(n)
        for i in range(4): d,t=seg(V,hc[i],hc[i+1]);b=d<best;best=np.where(b,d,best);pr=np.where(b,i+t,pr)
        pr=np.where(z>zt-.03,0,pr);chw(reg=='hair','cl_hair0',hc,'Head',np.ones(n),pr)
    Wt/=np.maximum(Wt.sum(1),1e-9)[:,None];R0=Wt.copy();a,b=reg[ed[:,0]],reg[ed[:,1]];pair=lambda p:np.isin(a,p)&np.isin(b,p);e2=ed[(a==b)|pair(['torso','skirt'])|pair(['torso','hair'])|pair(['torso','arm'])|pair(['arm','skirt'])]
    for _ in range(5):
        Q=Wt.copy();c=np.ones(n);np.add.at(Q,e2[:,0],Wt[e2[:,1]]);np.add.at(Q,e2[:,1],Wt[e2[:,0]]);np.add.at(c,e2[:,0],1);np.add.at(c,e2[:,1],1);Wt=Q/c[:,None]
    fg=(armd<.07)&(np.abs(x)>np.abs(J['hand_l'][0])-.02);Wt[fg]=R0[fg]*.7+Wt[fg]*.3
    o4=np.argsort(-Wt,1)[:,:4];K=np.zeros_like(Wt);np.put_along_axis(K,o4,np.take_along_axis(Wt,o4,1),1);Wt=K/K.sum(1)[:,None];o.vertex_groups.clear()
    for j,q in enumerate(nm):
        g=o.vertex_groups.new(name=q)
        for i in np.nonzero(Wt[:,j]>.004)[0]: g.add([int(i)],float(Wt[i,j]),'REPLACE')
    # what a dyer could dye: cloth, not skin, hair, hats or shoes (red = 1). Skin is whatever on neck, arms and chest has the colour of the face
    im0=IMG;T_=im0.size[0];px=np.empty(T_*T_*4,np.float32);im0.pixels.foreach_get(px);px=px.reshape(T_,T_,4)[...,:3];uvl=me.uv_layers[0].data;lv_=np.empty(len(me.loops),int);me.loops.foreach_get('vertex_index',lv_);uv_=np.empty(len(me.loops)*2);uvl.foreach_get('uv',uv_);uv_=uv_.reshape(-1,2);vc=np.zeros((n,3));q_=np.clip((uv_*T_).astype(int),0,T_-1);vc[lv_]=px[q_[:,1],q_[:,0]]
    top_=np.argmax(Wt,1);hb=np.isin(top_,[jx[q] for q in nm if q=='Head' or q.startswith(('hand_','foot_','ball_')+FING)]);hd_=J['Head'];fc=(top_==jx['Head'])&(np.abs(x)<.05)&(y<hd_[1]-.05)&(z>hd_[2]+.03)&(z<hd_[2]+.10);sk_=np.median(vc[fc],0) if fc.sum()>5 else np.array([.7,.5,.4]);ch=lambda q:q/np.maximum(q.sum(-1,keepdims=True),1e-3)
    near_=(np.linalg.norm(ch(vc)-ch(sk_),axis=1)<.035)&(np.abs(vc.sum(1)-sk_.sum())<.75);bare=near_&(np.isin(top_,[jx[q] for q in nm if q.startswith(('neck','lowerarm','upperarm','spine_03','clavicle'))]));dye=(~hb&~bare&(reg!='hair')).astype(float)
    for _ in range(2): q_=dye.copy();c_n=np.ones(n);np.add.at(q_,ed[:,0],dye[ed[:,1]]);np.add.at(q_,ed[:,1],dye[ed[:,0]]);np.add.at(c_n,ed[:,0],1);np.add.at(c_n,ed[:,1],1);dye=q_/c_n
    dye=ss(.35,.65,dye)
    for a_ in list(me.color_attributes): me.color_attributes.remove(a_)
    dc=me.color_attributes.new('Color','BYTE_COLOR','POINT')
    for i in range(n): dc.data[i].color=(float(dye[i]),0,0,1)
    # skirts that were melted to a leg are cut free
    bm=bmesh.new();bm.from_mesh(me);oi=bm.verts.layers.int.new('oi');bm.verts.ensure_lookup_table();bm.verts.index_update()
    for v in bm.verts: v[oi]=v.index
    kill=[f for f in bm.faces if {reg[v.index] for v in f.verts}>={'leg','skirt'} and max(v.co.z for v in f.verts)<cr-.08];kn=len(kill)
    if cloth: bmesh.ops.delete(bm,geom=kill,context='FACES')
    ca=np.array([['torso','skirt','hair','leg','arm'].index(reg[v[oi]]) for v in bm.verts]);IDX=np.array([v[oi] for v in bm.verts]);bm.verts.layers.int.remove(oi);bm.to_mesh(me);bm.free()
    e_=np.empty(len(me.edges)*2,int);me.edges.foreach_get('vertices',e_);e_=e_.reshape(-1,2);WW=Wt[IDX];ar=[jx[q] for q in ARMB+['upperarm_l','upperarm_r']];aw=WW[:,ar].sum(1);print('TEAR','new',ID,int((np.abs(aw[e_[:,0]]-aw[e_[:,1]])>.6).sum()),'where',[(np.round(V[IDX][q[0]],2).tolist(),reg[IDX][q[0]],np.round(V[IDX][q[1]],2).tolist(),reg[IDX][q[1]]) for q in e_[np.abs(aw[e_[:,0]]-aw[e_[:,1]])>.6][:10]],'flips',(int(toarm.sum()),int(tobody.sum())) if 'toarm' in dir() else '')
    return
    for p in me.polygons: p.use_smooth=True
    o.name='body';o.parent=arm;md=o.modifiers.new('Armature','ARMATURE');md.object=arm
    c_=me.color_attributes.new('region','BYTE_COLOR','POINT');pal=[(.8,.2,.2),(.2,.3,.9),(.9,.1,.9),(.1,.8,.1),(1,.6,0)]
    me.color_attributes.active_color=c_
    if len(ca)==len(me.vertices):
        for i in range(len(ca)): c_.data[i].color=(*pal[ca[i]],1)
    # ---- a picture of the parts and the bones, to check with the eye
    bpy.ops.object.mode_set(mode='OBJECT');cam=bpy.data.objects.new('c',bpy.data.cameras.new('c'));sce=bpy.context.scene;sce.collection.objects.link(cam);sce.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=2.05;sce.render.engine='BLENDER_WORKBENCH';sce.display.shading.color_type='VERTEX';sce.display.shading.show_xray=True;sce.display.shading.xray_alpha=.75;sce.render.resolution_x=460;sce.render.resolution_y=690
    cu=bpy.data.curves.new('b','CURVE');cu.dimensions='3D';cu.bevel_depth=.006
    for q,t in nxt.items(): sp=cu.splines.new('POLY');sp.points.add(1);sp.points[0].co=(*J[q],1);sp.points[1].co=(*J[t],1)
    co=bpy.data.objects.new('b',cu);sce.collection.objects.link(co)
    for i,d in enumerate(((0,-1,0),(1,0,0),(0,1,0))): d=Vector(d);cam.location=Vector((0,0,.98))+d*5;cam.rotation_euler=d.to_track_quat('Z','Y').to_euler();sce.render.filepath=OUT+f'/reg_{ID}_{i}.png';bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam);bpy.data.objects.remove(co);me.color_attributes.remove(c_);me.color_attributes.active_color_index=0
    # ---- legs straight down, as the game's animations expect; then stand on the ground
    bpy.ops.object.select_all(action='DESELECT');bpy.context.view_layer.objects.active=arm;arm.select_set(True);bpy.ops.object.mode_set(mode='POSE')
    for sd in'lr':
        for a_,b_ in(('thigh_','calf_'),('calf_','foot_')): pb=arm.pose.bones[a_+sd];h=pb.head.copy();d=arm.pose.bones[b_+sd].head-h;q=d.rotation_difference(Vector((0,0,-1)));pb.matrix=Matrix.Translation(h)@q.to_matrix().to_4x4()@Matrix.Translation(-h)@pb.matrix;bpy.context.view_layer.update()
        pb=arm.pose.bones['foot_'+sd];h=pb.head.copy();d=arm.pose.bones['ball_'+sd].head-h;e=math.hypot(d.x,d.y);q=Vector((d.x,d.y,0)).rotation_difference(Vector((0,-e,0)));pb.matrix=Matrix.Translation(h)@q.to_matrix().to_4x4()@Matrix.Translation(-h)@pb.matrix;bpy.context.view_layer.update()
    bpy.ops.object.mode_set(mode='OBJECT');bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier='Armature');bpy.context.view_layer.objects.active=arm;bpy.ops.object.mode_set(mode='POSE');bpy.ops.pose.armature_apply();bpy.ops.object.mode_set(mode='OBJECT')
    lw=min(v.co.z for v in me.vertices);Tm=Matrix.Translation((0,0,-lw));me.transform(Tm);arm.data.transform(Tm);md=o.modifiers.new('Armature','ARMATURE');md.object=arm
    NM='nc_'+ID;im=IMG;dst=OUT+f'/tex/{NM}_diffuse.png';im.filepath_raw=dst;im.file_format='PNG';im.save();im2=bpy.data.images.load(dst);mt=bpy.data.materials.new(NM+'.body');mt.use_nodes=True;t=mt.node_tree.nodes.new('ShaderNodeTexImage');t.image=im2;b=[q for q in mt.node_tree.nodes if q.type=='BSDF_PRINCIPLED'][0];mt.node_tree.links.new(t.outputs[0],b.inputs['Base Color']);b.inputs['Metallic'].default_value=0;mt.use_backface_culling=False
    me.materials.clear();me.materials.append(mt);arm.name=NM;me.calc_loop_triangles();bpy.ops.export_scene.gltf(filepath=OUT+f'/{NM}.gltf',export_format='GLTF_SEPARATE',export_texture_dir='tex',export_animations=False,export_skins=True,export_yup=True,export_tangents=False,export_vertex_color='ACTIVE')
    print('RIG',ID,'scale',round(sc,3),'belt',round(BELT,2),'hem',round(hem,2),'cloth',bool(cloth),'tail',bool(tail),'cape',bool(cape),'tris',len(me.loop_triangles),'cut',kn if cloth else 0,'to arm',int(toarm.sum()),'to body',int(tobody.sum()),'legs added',[(a_[0],round(min(a_[2]),1)) for a_ in add],{r:int((reg==r).sum()) for r in sorted(set(reg))},rep,flush=True)
for i in sys.argv[sys.argv.index('--')+1:]:
    try: run(i)
    except Exception as e:
        import traceback;print('RIGFAIL',i);traceback.print_exc()
