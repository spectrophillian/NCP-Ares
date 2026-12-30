import bpy,sys,math,heapq,numpy as np
from mathutils import Vector,Matrix
k=sys.argv[-1];S='/tmp/claude-1000/s/880693755564/scratchpad/';ID={'m':'mc_fighter','f':'mc_fighter_f'}[k]
bpy.ops.wm.open_mainfile(filepath=S+f'nw_{k}.blend');o=bpy.data.objects['body'];me=o.data
for q in list(bpy.data.objects):
    if q is not o: bpy.data.objects.remove(q,do_unlink=True)
n=len(me.vertices);V=np.empty(n*3);me.vertices.foreach_get('co',V);V=V.reshape(-1,3);x,y,z=V.T
ed=np.empty(len(me.edges)*2,int);me.edges.foreach_get('vertices',ed);ed=ed.reshape(-1,2)
def ss(a,b,t): t=np.clip((t-a)/(b-a),0,1);return t*t*(3-2*t)
A=np.array
if k=='m':
    B={'pelvis':(0,-.02,.97),'spine_01':(0,-.035,1.08),'spine_02':(0,-.04,1.18),'spine_03':(0,-.03,1.29),'neck_01':(0,.01,1.565),'Head':(0,-.005,1.66),'top':(0,-.02,1.85)}
    L={'clavicle':(.03,.0,1.515),'upperarm':(.205,.025,1.475),'lowerarm':(.385,.0,1.25),'hand':(.527,-.078,1.05),'thigh':(.105,-.02,.955),'calf':(.183,-.022,.50),'foot':(.212,.018,.115),'ball':(.225,-.09,.035)}
    m_=(.58,-.096,.976);XX=(.112,.982,-.155);YY=(-.574,.191,.797);TIP=(.62,-.11,.92)
    F={'thumb':[(205,110),(165,165),(142,212),(120,255)],'index':[(216,200),(182,432)],'middle':[(268,200),(258,470)],'ring':[(325,203),(342,450)],'pinky':[(372,212),(418,382)]}
    zs=[1.05,.94,.83,.72,.62];hem=.54;LR=([.0,.3,.42,.5,.6,.75,.95],[.13,.105,.118,.105,.10,.105,.115]);RU,RF=.092,.085;sc=1.0;Ltop=.90
else:
    B={'pelvis':(0,-.0,.985),'spine_01':(0,-.01,1.09),'spine_02':(0,-.01,1.19),'spine_03':(0,.01,1.30),'neck_01':(0,.03,1.55),'Head':(0,.012,1.635),'top':(0,0,1.82)}
    L={'clavicle':(.025,.03,1.505),'upperarm':(.158,.038,1.48),'lowerarm':(.273,.034,1.215),'hand':(.368,-.008,.985),'thigh':(.092,.01,.965),'calf':(.160,.028,.53),'foot':(.197,.05,.115),'ball':(.212,-.05,.032)}
    m_=(.4,-.029,.904);XX=(.094,.971,-.222);YY=(-.378,.241,.894);TIP=(.425,-.045,.845)
    F={'thumb':[(178,85),(160,165),(154,235),(152,302)],'index':[(222,228),(232,462)],'middle':[(262,226),(284,462)],'ring':[(300,224),(332,420)],'pinky':[(338,215),(358,360)]}
    zs=[1.11,1.01,.92,.83,.74];hem=.68;LR=([.0,.3,.42,.5,.6,.75,.95],[.13,.095,.085,.085,.088,.098,.115]);RU,RF=.075,.075;sc=.96;Ltop=.93
J={a:A(b,float) for a,b in B.items()}
for a,b in L.items():
    for s,g in(('l',1),('r',-1)): J[f'{a}_{s}']=A(b,float)*[g,1,1]
# which side is +x?  characters face -Y, so their left is +X
OUT=np.cross(A(XX),A(YY));OUT/=np.linalg.norm(OUT)
FJ={}
for s,g in(('l',1),('r',-1)):
    G=A([g,1,1])
    for f,p in F.items():
        if len(p)==2: a,b=A(p[0],float),A(p[1],float);p=[a,a+(b-a)*.42,a+(b-a)*.71,b]
        P3=[]
        for i,q in enumerate(p):
            u=(q[0]-300)/600*.26;v=(300-q[1])/600*.26;c=(A(m_)+u*A(XX)+v*A(YY))
            R=V*G-c;d=R@OUT;lat=np.hypot(R@A(XX),R@A(YY));near=(lat<(.011 if i else .016))&(np.abs(d)<.06)
            if i==3: near=(lat<.016)&(np.abs(d)<.06)
            w=(d[near].min()+d[near].max())/2 if near.sum()>1 else 0
            P3.append((c+w*OUT)*G)
        FJ[f'{f}_{s}']=P3
def seg(P,a,b):
    t=np.clip(((P-a)@(b-a))/((b-a)@(b-a)),0,1);return np.linalg.norm(P-(a+t[:,None]*(b-a)),axis=1),t
# ---- regions
reg=np.full(n,'',object)
armd={};legd={}
for s,g in(('l',1),('r',-1)):
    a,b,c=J['upperarm_'+s],J['lowerarm_'+s],J['hand_'+s];armd[s]=np.minimum(np.minimum(seg(V,a,b)[0],seg(V,b,c)[0]),seg(V,c,A(TIP)*[g,1,1])[0])
    legd[s]=np.minimum(seg(V,J['thigh_'+s],J['calf_'+s])[0],seg(V,J['calf_'+s],J['foot_'+s]*[1,1,0])[0])/np.interp(z,*LR)
ad=np.minimum(armd['l'],armd['r']);ld=np.minimum(legd['l'],legd['r'])
isarm=np.zeros(n,bool)
for s,g in(('l',1),('r',-1)):
    a,b=J['upperarm_'+s],J['lowerarm_'+s];d=(b-a)/np.linalg.norm(b-a);t=(V-a)@d
    m=(t>.03)&(armd[s]<np.where(t<.28,RU,RF+.02))&(x*g>J['upperarm_l'][0]-.01);reg[m]='arm_'+s
reg[(z<hem)]='leg'
free=(z>=hem)&(z<zs[0]+.03)&(reg=='')
from mathutils.bvhtree import BVHTree
me.calc_loop_triangles();bv=BVHTree.FromPolygons([tuple(p) for p in V],[tuple(t.vertices) for t in me.loop_triangles])
ax={s:(J['thigh_'+s],J['calf_'+s]) for s in'lr'}
def axis(s,zz): a,b=ax[s];t=(a[2]-zz)/(a[2]-b[2]);return a+(b-a)*t
for zz in np.arange(.5,1.0,.05):
    c=Vector(axis('l',zz));h=[bv.ray_cast(c,Vector((math.cos(q),math.sin(q),0)))[3] or 9 for q in np.linspace(0,2*math.pi,16,endpoint=False)];print('RAD %.2f'%zz,' '.join('%3d'%(w*1000) for w in h))
for i in np.nonzero(free)[0]:
    s='l' if x[i]>0 else 'r';c=axis(s,z[i]);d=V[i]-c;L0=np.linalg.norm(d);best=False
    for dz in(0,.03,-.03):
        c2=axis(s,z[i]+dz);d=V[i]-c2;L0=np.linalg.norm(d);h=bv.ray_cast(Vector(c2),Vector(d/L0))
        if h[3] is not None and h[3]>=L0-.003: best=True
    reg[i]='leg' if best and z[i]<Ltop and ld[i]<1.45 else 'skirt'
# the trousers are near-black: anything lighter or brown lying on the thigh is coat trim
im=[i for i in bpy.data.images if i.size[0]>=2048 and 'metal' not in i.name and 'rough' not in i.name and i.colorspace_settings.name=='sRGB'][0];iw,ih=im.size;px=np.empty(iw*ih*4,np.float32);im.pixels.foreach_get(px);px=px.reshape(ih,iw,4)
nl=len(me.loops);uvq=np.empty(nl*2);me.uv_layers[0].data.foreach_get('uv',uvq);uvq=uvq.reshape(-1,2);lvq=np.empty(nl,int);me.loops.foreach_get('vertex_index',lvq)
cq=px[np.clip((uvq[:,1]%1*ih).astype(int),0,ih-1),np.clip((uvq[:,0]%1*iw).astype(int),0,iw-1),:3];mc=np.zeros((n,3));np.maximum.at(mc,lvq,cq);lumq=mc.mean(1);tr=free&(reg=='leg')&((lumq>.30)|(mc[:,0]-mc[:,2]>.07))&(ld>.8);print('trim',im.name,int(tr.sum()));reg[tr]='skirt'
if True:
    for _ in range(4):
        new=reg.copy();nb=[[] for _ in range(n)]
        for a,b in ed: nb[a].append(b);nb[b].append(a)
        for i in np.nonzero(free)[0]:
            q=[reg[j] for j in nb[i] if reg[j] in('leg','skirt')]
            if q:
                c=max(set(q),key=q.count)
                if q.count(c)>.6*len(q): new[i]=c
        reg=new
if k=='m':
    tail=(z>1.42)&(y>np.interp(z,[1.42,1.5,1.55,1.6,1.65,1.75,1.84],[.13,.128,.115,.095,.09,.095,.09]));reg[tail]='hair'
    reg[(reg=='')&(z>1.62)&(y<.07)]='head'
else: reg[(reg=='')&((z>1.60)|((z>1.49)&(y<-.045)&(np.abs(x)>.055)&(np.abs(x)<.115)))]='head'
reg[(reg=='')&(z>zs[0]+.03)&(z<1.6)]='torso'
adj=[[] for _ in range(n)]
for a,b in ed: w=np.linalg.norm(V[a]-V[b]);adj[a].append((b,w));adj[b].append((a,w))
D=np.where(reg!='',0.,1e9);Q=[(0.,int(i)) for i in np.nonzero(reg!='')[0]];heapq.heapify(Q)
while Q:
    d,i=heapq.heappop(Q)
    if d>D[i]: continue
    for j,w in adj[i]:
        if d+w<D[j]: D[j]=d+w;reg[j]=reg[i];heapq.heappush(Q,(d+w,int(j)))
reg[reg=='']='torso'
for _ in range(3): # majority vote removes specks
    new=reg.copy()
    for i in range(n):
        q=[reg[j] for j,_w in adj[i]]
        if q:
            c=max(set(q),key=q.count)
            if q.count(c)>=.75*len(q): new[i]=c
    reg=new
print(ID,{r:int((reg==r).sum()) for r in sorted(set(reg))})
# ---- armature
import os,subprocess,tempfile   # (the hero these joints were measured on, from the history of this repository: later heroes have other bones)
_d=tempfile.mkdtemp();_r=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')
subprocess.run('git -C "%s" archive ec6d5d6 assets/chars/mh/hero_m.gltf assets/chars/mh/hero_m.bin assets/chars/mh/tex | tar -x -C "%s"'%(_r,_d),shell=True,check=True)
bpy.ops.import_scene.gltf(filepath=_d+'/assets/chars/mh/hero_m.gltf')
arm=[a for a in bpy.data.objects if a.type=='ARMATURE'][0]
for q in list(bpy.data.objects):
    if q not in(o,arm): bpy.data.objects.remove(q,do_unlink=True)
bpy.ops.object.select_all(action='DESELECT');bpy.context.view_layer.objects.active=arm;arm.select_set(True);arm.parent=None;bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
bpy.ops.object.mode_set(mode='EDIT');eb=arm.data.edit_bones
for b in list(eb):
    if b.name.startswith('cl_'): eb.remove(b)
    else: b.use_connect=False
nxt={'pelvis':'spine_01','spine_01':'spine_02','spine_02':'spine_03','spine_03':'neck_01','neck_01':'Head','Head':'top'}
for s in'lr': nxt.update({'clavicle_'+s:'upperarm_'+s,'upperarm_'+s:'lowerarm_'+s,'lowerarm_'+s:'hand_'+s,'thigh_'+s:'calf_'+s,'calf_'+s:'foot_'+s,'foot_'+s:'ball_'+s})
for a,t in nxt.items(): eb[a].head=Vector(J[a]);eb[a].tail=Vector(J[t])
for s in'lr':
    eb['hand_'+s].head=Vector(J['hand_'+s]);eb['hand_'+s].tail=Vector(FJ['middle_'+s][0])
    b=eb['ball_'+s];b.head=Vector((*J['ball_'+s][:2],J['foot_'+s][2]));eb['foot_'+s].tail=b.head.copy();b.tail=b.head+(b.head-Vector(J['foot_'+s]))*Vector((1,1,0))*.6
    for f in F:
        for i in range(3):
            b=eb[f'{f}_0{i+1}_{s}'];b.head=Vector(FJ[f'{f}_{s}'][i]);b.tail=Vector(FJ[f'{f}_{s}'][i+1])
eb['root'].head=(0,0,0);eb['root'].tail=(0,0,.3)
known=set(nxt)|{f'{f}_0{i}_{s}' for f in F for i in(1,2,3) for s in'lr'}|{f'{q}_{s}' for q in('hand','ball') for s in'lr'}|{'root'}
print('other bones',[b.name for b in eb if b.name not in known])
def chain(name,parent,pts):
    p=eb[parent]
    for i in range(len(pts)-1):
        b=eb.new(f'{name}_{i}');b.head=Vector(pts[i]);b.tail=Vector(pts[i+1]);b.parent=p;p=b
    b=eb.new(f'{name}_tip');b.head=Vector(pts[-1]);b.tail=Vector(pts[-1])+(Vector(pts[-1])-Vector(pts[-2]))*.2;b.parent=p
    return A([list(map(float,q)) for q in pts])
NS=12;c0=J['pelvis'][:2];ang=np.arctan2(y-c0[1],x-c0[0]);sm=reg=='skirt';rr=np.hypot(x-c0[0],y-c0[1]);sk=[]
for i in range(NS):
    a=-math.pi+2*math.pi*i/NS;pts=[]
    for zz in zs:
        w=sm&(np.abs(z-zz)<.06)&(np.abs((ang-a+math.pi)%(2*math.pi)-math.pi)<.3)
        r=np.percentile(rr[w],70) if w.sum()>3 else (math.hypot(pts[-1][0]-c0[0],pts[-1][1]-c0[1])*1.08 if pts else .15);pts.append((c0[0]+math.cos(a)*r,c0[1]+math.sin(a)*r,zz))
    sk.append(chain(f'cl_skirt{i}','pelvis',pts))
hc=None
if k=='m':
    w=reg=='hair';hz=[1.84,1.74,1.64,1.54,1.44];pts=[(0,.06,1.86)]
    for zz in hz[1:]:
        q=w&(np.abs(z-zz)<.04);pts.append((float(np.median(x[q])),float(np.median(y[q])),zz))
    hc=chain('cl_hair0','Head',pts);print('tail',np.round(hc,2).tolist())
bpy.ops.object.mode_set(mode='OBJECT')
# ---- weights
names=[b.name for b in arm.data.bones];ix={a:i for i,a in enumerate(names)};W=np.zeros((n,len(names)))
def add(m,b,w=1.0): W[m,ix[b]]+=(w[m] if hasattr(w,'__len__') else w)
body=(reg=='torso')|(reg=='head');ks=['pelvis','spine_01','spine_02','spine_03','neck_01','Head'];acc=np.ones(n)
lev=[None]+[ss(J[ks[i]][2]-.05,J[ks[i]][2]+.05,z) for i in range(1,5)]
jaw=ss(-.03,-.07,y);hj=J['Head'][2]-.02-.045*jaw;lev.append(ss(hj-.03+.01*jaw,hj+.03-.01*jaw,z));lev[5]=np.where((reg=='head')&(z>1.45)&(y<-.045),1,lev[5]) if k=='f' else lev[5]
lev[4]=np.maximum(lev[4],lev[5])
for i in range(6): up=lev[i+1] if i<5 else np.zeros(n);add(body,ks[i],acc*(1-up));acc=acc*up
def fing(m,s):
    best=np.full(n,1e9);bf=np.zeros(n,int);bt=np.zeros(n);fs=list(F)
    for q,f in enumerate(fs):
        P=FJ[f'{f}_{s}']
        for i in range(3):
            d,t=seg(V,P[i],P[i+1]);b=d<best;best=np.where(b,d,best);bf=np.where(b,q,bf);bt=np.where(b,i+t,bt)
    fd=(J['hand_'+s]-J['lowerarm_'+s]);fd/=np.linalg.norm(fd)
    for q,f in enumerate(fs):
        mm=m&(bf==q);r=.30 if f!='thumb' else .4;on=ss(.0,.34 if f!='thumb' else .45,bt)   # palm -> first joint
        a=ss(1-.16,1+.16,bt);b=ss(2-.16,2+.16,bt)
        add(mm,'hand_'+s,1-on);add(mm,f+'_01_'+s,on*(1-a));add(mm,f+'_02_'+s,on*a*(1-b));add(mm,f+'_03_'+s,on*a*b)
for s,g in(('l',1),('r',-1)):
    a,b,c=(J[q+s] for q in('upperarm_','lowerarm_','hand_'));m=reg=='arm_'+s
    bis=(b-a)/np.linalg.norm(b-a)+(c-b)/np.linalg.norm(c-b);bis/=np.linalg.norm(bis);e=ss(-.045,.045,(V-b)@bis)
    hd=(c-b)/np.linalg.norm(c-b);h=ss(-.02,.025,(V-c)@hd);tw=ss(.0,.24,(V-b)@hd)
    add(m,'upperarm_'+s,1-e);add(m,'lowerarm_'+s,e*(1-h))
    hm=m&(h>0);keep=W[hm].copy();W[hm]=0;fing(hm,s);W[hm]=W[hm]*(e*h)[hm][:,None]+keep
    # shoulder
    d=(b-a)/np.linalg.norm(b-a);t=(V-a)@d;near=ss(RU+.045,RU+.005,armd[s])
    m=reg=='torso';u=ss(-.05,.07,t)*near*(x*g>0);cl=ss(.05,.16,x*g)*ss(1.34,1.46,z)*(1-u)*.75
    W[m]*=(1-u-cl)[m][:,None];add(m,'upperarm_'+s,u);add(m,'clavicle_'+s,cl)
    m=(reg=='leg')&(x*g>0);kz=J['calf_l'][2];kn=1-ss(kz-.065,kz+.065,z);an=1-ss(.09,.17,z);td=(J['ball_'+s]-J['foot_'+s])[:2];td/=np.linalg.norm(td);to=ss(-.02,.03,(V[:,:2]-J['ball_'+s][:2])@td)
    hp=ss(.86,1.0,z)*.6;add(m,'thigh_'+s,(1-kn)*(1-hp));add(m,'pelvis',(1-kn)*hp);add(m,'calf_'+s,kn*(1-an));add(m,'foot_'+s,kn*an*(1-to));add(m,'ball_'+s,kn*an*to)
def chw(m,name,pts,base,kk=1.0,param=None):
    f=np.interp(-z,-pts[:,2],np.arange(len(pts))) if param is None else param;w0=ss(0,.7,f);add(m,base,(1-w0)*kk);gq=np.clip(f-.5,0,len(pts)-2);i0=np.floor(gq).astype(int);fr=ss(0,1,gq-i0);i1=np.minimum(i0+1,len(pts)-2)
    for j in range(len(pts)-1): add(m,f'{name}_{j}',w0*kk*((i0==j)*(1-fr)+(i1==j)*fr))
m=reg=='skirt';fa=(ang+math.pi)/(2*math.pi)*NS
for i in range(NS):
    d=np.abs((fa-i+NS/2)%NS-NS/2);q=np.clip(1-d,0,1);chw(m&(q>0),f'cl_skirt{i}',sk[i],'pelvis',q)
if hc is not None:
    best=np.full(n,1e9);pr=np.zeros(n)
    for i in range(4): d,t=seg(V,hc[i],hc[i+1]);b=d<best;best=np.where(b,d,best);pr=np.where(b,i+t,pr)
    pr=np.where((y<.1)&(z>1.8),0,pr);chw(reg=='hair','cl_hair0',hc,'Head',1.0,pr)
W/=np.maximum(W.sum(1),1e-9)[:,None]
grp=np.select([reg=='hair',(reg=='leg')&(z<Ltop-.05)&(x>0),(reg=='leg')&(z<Ltop-.05),(reg=='skirt')&(z<zs[0]-.1)],[1,2,3,4],0);hand=(np.minimum(*[np.linalg.norm(V-J['hand_'+s],axis=1) for s in'lr'])<.2)&np.isin(reg,['arm_l','arm_r'])
ok=((grp[ed[:,0]]==grp[ed[:,1]])|(np.isin(grp[ed],[0,2]).all(1))|(np.isin(grp[ed],[0,3]).all(1))|(np.isin(grp[ed],[0,4]).all(1)))&~(hand[ed].any(1));E2=ed[ok]
for _ in range(5):
    Q=W.copy();c=np.ones(n);np.add.at(Q,E2[:,0],W[E2[:,1]]);np.add.at(Q,E2[:,1],W[E2[:,0]]);np.add.at(c,E2[:,0],1);np.add.at(c,E2[:,1],1);W=Q/c[:,None]
o4=np.argsort(-W,1)[:,:4];K=np.zeros_like(W);np.put_along_axis(K,o4,np.take_along_axis(W,o4,1),1);W=K/K.sum(1)[:,None]
for g in list(o.vertex_groups): o.vertex_groups.remove(g)
for j,nm in enumerate(names):
    g=o.vertex_groups.new(name=nm)
    for i in np.nonzero(W[:,j]>.004)[0]: g.add([int(i)],float(W[i,j]),'REPLACE')
# cut faces that fuse a leg to the cloth hanging beside it, and the tail to the back
import bmesh
bm=bmesh.new();bm.from_mesh(me);bm.verts.ensure_lookup_table()
def bad(f):
    q={reg[v.index] for v in f.verts};zt=max(v.co.z for v in f.verts)
    return (q>={'leg','skirt'} and zt<Ltop-.02) or (q&{'hair'} and q&{'torso'})
kill=[f for f in bm.faces if bad(f)];print('bridges cut',len(kill));bmesh.ops.delete(bm,geom=kill,context='FACES');bm.to_mesh(me);bm.free()
for p in me.polygons: p.use_smooth=True
if sc!=1: Kx=Matrix.Scale(sc,4);me.transform(Kx);arm.data.transform(Kx)
o.parent=arm;md=o.modifiers.new('Armature','ARMATURE');md.object=arm
# legs straight down, so the game's animations don't come out bow-legged
bpy.ops.object.select_all(action='DESELECT');bpy.context.view_layer.objects.active=arm;arm.select_set(True);bpy.ops.object.mode_set(mode='POSE')
for sd in'lr':
    for a_,b_ in(('thigh_','calf_'),('calf_','foot_')):
        pb=arm.pose.bones[a_+sd];h=pb.head.copy();d=arm.pose.bones[b_+sd].head-h;q=d.rotation_difference(Vector((0,0,-1)));pb.matrix=Matrix.Translation(h)@q.to_matrix().to_4x4()@Matrix.Translation(-h)@pb.matrix;bpy.context.view_layer.update()
    pb=arm.pose.bones['foot_'+sd];h=pb.head.copy();d=arm.pose.bones['ball_'+sd].head-h;want=Vector((0,-math.hypot(d.x,d.y),0));q=d.rotation_difference(want)
    pb.matrix=Matrix.Translation(h)@q.to_matrix().to_4x4()@Matrix.Translation(-h)@pb.matrix;bpy.context.view_layer.update()
    pb.rotation_mode='QUATERNION'
bpy.ops.object.mode_set(mode='OBJECT');bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier='Armature')
bpy.context.view_layer.objects.active=arm;bpy.ops.object.mode_set(mode='POSE');bpy.ops.pose.armature_apply();bpy.ops.object.mode_set(mode='OBJECT')
low=min(v.co.z for v in me.vertices);print('sole',round(low,3));Tm=Matrix.Translation((0,0,-low));me.transform(Tm);arm.data.transform(Tm);md=o.modifiers.new('Armature','ARMATURE');md.object=arm
# debug view, before the material is replaced
ca=me.color_attributes.new('region','BYTE_COLOR','POINT');pal={'torso':(.8,.2,.2),'skirt':(.2,.3,.9),'hair':(.9,.1,.9),'head':(1,.8,.5),'leg':(.1,.8,.1),'arm_l':(1,.6,0),'arm_r':(1,.9,0)}
for i in range(len(me.vertices)): ca.data[i].color=(*pal[reg[i]],1) if i<len(reg) else (0,0,0,1)
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c'));sce=bpy.context.scene;sce.collection.objects.link(cam);sce.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=2;arm.show_in_front=True
sce.render.engine='BLENDER_WORKBENCH';sce.display.shading.color_type='VERTEX';sce.render.resolution_x=sce.render.resolution_y=800
for i,d in enumerate(((0,-1,0),(1,0,0),(0,1,0),(.3,-.4,-1))):
    d=Vector(d).normalized();cam.location=Vector((0,0,.95))+d*5;cam.rotation_euler=d.to_track_quat('Z','Y').to_euler();sce.render.filepath=S+f'r3_{k}{i}.png';bpy.ops.render.render(write_still=True)
bpy.data.objects.remove(cam);me.color_attributes.remove(ca)
import glob
src=[p for p in glob.glob(S+f'new/{k}/*/*tri.png')][0];im=bpy.data.images.load(src);im.scale(2048,2048);dst=S+f'rigout3/tex/{ID}_diffuse.png';im.filepath_raw=dst;im.file_format='PNG';im.save();im2=bpy.data.images.load(dst)
mt=bpy.data.materials.new(ID+'.body');mt.use_nodes=True;t=mt.node_tree.nodes.new('ShaderNodeTexImage');t.image=im2;b=[q for q in mt.node_tree.nodes if q.type=='BSDF_PRINCIPLED'][0];mt.node_tree.links.new(t.outputs[0],b.inputs['Base Color']);b.inputs['Roughness'].default_value=1
me.materials.clear();me.materials.append(mt);arm.name=ID;me.calc_loop_triangles();print('TRIS',len(me.loop_triangles))
bpy.ops.wm.save_as_mainfile(filepath=S+f'rigout3/{ID}.blend')
bpy.ops.export_scene.gltf(filepath=S+f'rigout3/{ID}.gltf',export_format='GLTF_SEPARATE',export_texture_dir='tex',export_animations=False,export_skins=True,export_yup=True,export_tangents=True)
