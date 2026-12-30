import bpy,math,json,sys,numpy as np
from mathutils import Vector,Matrix
S='/tmp/claude-1000/s/880693755564/scratchpad/'
OUT=S+'rigout/';import os;os.makedirs(OUT+'tex',exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=S+'fem_mid3.blend')
o=bpy.data.objects['body'];me=o.data
# the sword fused into her hand
import bmesh
def segd(p,a,b):
    a,b=Vector(a),Vector(b);t=max(0,min(1,(p-a).dot(b-a)/(b-a).length_squared));return (p-a.lerp(b,t)).length
q=bmesh.new();q.from_mesh(me);kl=[]
for v in q.verts:
    p=v.co
    if p.x>-.15 or p.z>1.1: continue
    if p.z<.80 and segd(p,(-.275,-.03,.8),(-.56,-.38,.18))<.07: kl.append(v)
    elif p.z<.86 and segd(p,(-.245,.03,.86),(-.245,.03,.45))<.045: kl.append(v)
    elif p.z<.905 and segd(p,(-.225,.01,.92),(-.285,-.04,.78))<.065: kl.append(v)
    elif .985<p.z<1.09 and p.x>-.205 and segd(p,(-.158,.087,1.2),(-.222,.058,1.0))>.036 and p.y<.06: kl.append(v)
print('sword verts',len(kl));bmesh.ops.delete(q,geom=kl,context='VERTS');q.to_mesh(me);q.free()
PIV=Vector((.065,.10,0));R=Matrix.Rotation(math.radians(-20),4,'Z')
X=R@Matrix.Translation(-PIV);O0=np.empty(len(me.vertices)*3);me.vertices.foreach_get('co',O0);ox,oy,oz=O0.reshape(-1,3).T;me.transform(X)
n=len(me.vertices);V=np.empty(n*3);me.vertices.foreach_get('co',V);V=V.reshape(-1,3)
def P(x,y,z): return np.array(X@Vector((x,y,z)))
J={'pelvis':P(.08,.085,.97),'spine_01':P(.085,.072,1.07),'spine_02':P(.09,.065,1.16),'spine_03':P(.09,.075,1.27),
'neck_01':P(.053,.145,1.53),'Head':P(.055,.12,1.635),'top':P(.055,.12,1.82),
'clavicle_r':P(.025,.15,1.48),'upperarm_r':P(-.092,.112,1.465),'lowerarm_r':P(-.158,.087,1.2),'hand_r':P(-.222,.058,1.0),
'clavicle_l':P(.08,.17,1.48),'upperarm_l':P(.165,.207,1.465),'lowerarm_l':P(.237,.223,1.2),'hand_l':P(.306,.188,1.0),
'thigh_r':P(.0,.06,.96),'calf_r':P(-.045,.13,.52),'foot_r':P(-.078,.15,.13),'ball_r':P(-.1,.075,.03),
'thigh_l':P(.16,.112,.96),'calf_l':P(.243,.14,.52),'foot_l':P(.318,.155,.13),'ball_l':P(.34,.075,.03)}
HT={'r':P(-.226,.045,.91),'l':P(.312,.155,.885)}
for k in('thigh_l','calf_l','foot_l','ball_l','hand_l','lowerarm_l','upperarm_l','thigh_r','calf_r','upperarm_r','lowerarm_r','hand_r','Head','neck_01'): print(k,J[k].round(3))
# colours
img=[i for i in bpy.data.images if i.size[0]==4096]
bc=None
for m in me.materials:
    for nd in m.node_tree.nodes:
        if nd.type=='BSDF_PRINCIPLED':
            for l in nd.inputs['Base Color'].links: bc=l.from_node.image
print('base',bc.name,bc.size[:])
bc.scale(1024,1024);px=np.array(bc.pixels[:]).reshape(1024,1024,-1)[:,:,:3]
uv=np.empty(len(me.loops)*2);me.uv_layers[0].data.foreach_get('uv',uv);uv=uv.reshape(-1,2)
lv=np.empty(len(me.loops),int);me.loops.foreach_get('vertex_index',lv)
C=np.zeros((n,3));cnt=np.zeros(n);c=px[(uv[:,1]*1024).astype(int)%1024,(uv[:,0]*1024).astype(int)%1024];np.add.at(C,lv,c);np.add.at(cnt,lv,1);C/=np.maximum(cnt,1)[:,None]
lum=C.mean(1);print('lum pct',np.percentile(lum,[5,25,50,75,95]).round(2))
ed=np.empty(len(me.edges)*2,int);me.edges.foreach_get('vertices',ed);ed=ed.reshape(-1,2)
def seg(p,a,b):
    ab=b-a;t=np.clip(((p-a)@ab)/(ab@ab),0,1);return np.linalg.norm(p-(a+t[:,None]*ab),axis=1),t
x,y,z=V.T
ss=lambda a,b,v:(lambda t:t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1))
def smooth_mask(m,it=4,th=.5):
    m=m.astype(float)
    for _ in range(it):
        a=m.copy();k=np.ones(n);np.add.at(a,ed[:,0],m[ed[:,1]]);np.add.at(a,ed[:,1],m[ed[:,0]]);np.add.at(k,ed[:,0],1);np.add.at(k,ed[:,1],1);m=a/k
    return m>th
# --- segmentation
dark=lum<.16
back=np.interp(z,[1.03,1.2,1.3,1.4,1.45,1.5,1.55,1.6,1.65],[.095,.095,.095,.123,.11,.105,.095,.065,.05])
armd={};tt={}
for s in 'lr':
    u,_=seg(V,J['upperarm_'+s],J['lowerarm_'+s]);f,_=seg(V,J['lowerarm_'+s],J['hand_'+s]);h,_=seg(V,J['hand_'+s],HT[s]);armd[s]=(u,f,h)
hair=(z>.96)&dark&((y>back)|((z>1.2)&(z<1.55)&(x<-.19)&(np.minimum(armd['r'][0],armd['r'][1])>.075)))
hair|=(z>1.655)&(y>J['Head'][1]+.03)
hair&=~((z>1.45)&(z<1.6)&(y<.06))
hair=smooth_mask(hair)|((z>.93)&(z<1.4)&(y>.105)&(lum<.24)&(np.abs(C[:,2]-C[:,0])<.07)&(np.minimum(*[np.minimum(q[0],q[1]) for q in armd.values()])>.06))
headm=(z>1.6)&~hair
leg=np.zeros(n,bool);legs={}
for s in 'lr':
    a,_=seg(V,J['thigh_'+s],J['calf_'+s]);b,_=seg(V,J['calf_'+s],J['foot_'+s]);c_,_=seg(V,J['foot_'+s],J['ball_'+s]);legs[s]=np.minimum(np.minimum(a,b),c_)
legd=np.minimum(legs['l'],legs['r'])
LZ=[.1,.2,.3,.45,.6,.8,.95];LC={'r':(LZ,[-.08,-.073,-.069,-.056,-.033,-.019,-.015],[.137,.135,.146,.144,.1125,.071,.045]),'l':(LZ,[.32,.31,.294,.26,.225,.2,.17],[.14,.14,.152,.154,.123,.108,.12])}
legd=np.minimum(*[np.hypot(ox-np.interp(oz,c[0],c[1]),oy-np.interp(oz,c[0],c[2])) for c in LC.values()])
leg=(z<.155)|((z<.93)&(legd<np.interp(z,[.155,.2,.3,.45,.6,.8,.93],[.06,.047,.049,.062,.062,.079,.088])))
leg=smooth_mask(leg,2)
region=np.full(n,'torso',object)
armv={}
for s,sg in(('l',1),('r',-1)):
    u,f,h=armd[s];ax=np.interp(z,[1.16,1.3,1.4,1.5],[J['lowerarm_'+s][0]*sg-.075,.112,.112,.115])
    armv[s]=(x*sg>ax)&(z>1.1)&(z<1.52)&(y<.16)&(y>.0)&~hair
    fore=((f<.062)&(z<1.22))|((h<.075)&(z<.96)&(z>.79)&(C[:,0]-C[:,2]>.02))|((h<.05)&(z<.96)&(z>.79))
    region[armv[s]]='arm_'+s
    region[smooth_mask(fore,1)&(region!='torso2')]='arm_'+s
region[(region=='torso')&(z<1.06)]='skirt'
region[leg]='leg';region[headm]='head';region[hair]='hair'
# settle uncertain vertices by walking the surface from the certain ones
import heapq
fmin={s:np.minimum(armd[s][1],armd[s][2]) for s in'lr'}
free=(z>.24)&(z<1.31)&~leg&~hair&((ox>.13)|(ox<-.06)|(fmin['l']<.12)|(fmin['r']<.12))
ua={s:armd[s][0] for s in'lr'}
seed=np.full(n,'',object);seed[~free]=region[~free]
for s in'lr': seed[free&((fmin[s]<.045)|((ua[s]<.055)&(z>1.2)))]='arm_'+s
af={s:np.minimum(fmin[s],ua[s]) for s in'lr'}
seed[free&(ox>np.interp(z,[.3,.45,.6,.7,.8,.95,1.1,1.25],[.44,.43,.385,.33,.295,.21,.15,.14]))&(oy>np.interp(z,[.3,.45,.6,.8,.95,1.1,1.25],[.1,.08,.14,.2,.225,.225,.25]))&(af['l']>.06)&(z>.28)]='sleeve_l'
seed[free&(ox<np.interp(z,[.66,.8,.95,1.1,1.25],[-.14,-.125,-.118,-.085,-.07]))&(oy>np.interp(z,[.66,.8,.9,1.1],[.165,.155,.07,.0]))&(z>.68)&(af['r']>.06)]='sleeve_r'
seed[free&(z<1.0)&(ox>0)&((ox<np.interp(z,[.24,.45,.6,.8,.95],[.42,.36,.29,.23,.16]))|((oy<.15)&(z>.7)))&(fmin['l']>.06)]='skirt'
seed[free&(z<1.0)&(ox<0)&((ox>np.interp(z,[.66,.8,.95],[-.11,-.08,-.075]))|(z<.62))&(fmin['r']>.06)]='skirt'
seed[free&(z>1.06)&(ox>-.05)&(ox<.2)&(oy<.17)&(af['l']>.06)&(af['r']>.06)]='torso'
adj=[[] for _ in range(n)]
for a,b in ed: 
    d=float(np.linalg.norm(V[a]-V[b]));adj[a].append((b,d));adj[b].append((a,d))
D=np.full(n,1e9);L=seed.copy();Q=[(0.0,int(i)) for i in np.nonzero(seed!='')[0]]
for _,i in Q: D[i]=0
heapq.heapify(Q)
while Q:
    d,i=heapq.heappop(Q)
    if d>D[i]: continue
    for j,w in adj[i]:
        if d+w<D[j]: D[j]=d+w;L[j]=L[i];heapq.heappush(Q,(d+w,int(j)))
L[L=='']='torso'
for s in'lr': L[(L=='arm_'+s)&(lum<.17)&(z>1.12)&(z<1.33)&(np.minimum(armd[s][0],armd[s][1])>.065)]='hair'
L[(L=='torso')&(z<1.06)&free]='skirt';region=L
print({r:int((region==r).sum()) for r in set(region)})
# --- armature from the current hero, cloth bones removed
import os,subprocess,tempfile   # (the hero these joints were measured on, from the history of this repository: later heroes have other bones)
_d=tempfile.mkdtemp();_r=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')
subprocess.run('git -C "%s" archive ec6d5d6 assets/chars/mh/hero_m.gltf assets/chars/mh/hero_m.bin assets/chars/mh/tex | tar -x -C "%s"'%(_r,_d),shell=True,check=True)
bpy.ops.import_scene.gltf(filepath=_d+'/assets/chars/mh/hero_m.gltf')
arm=[a for a in bpy.data.objects if a.type=='ARMATURE'][0]
for q in list(bpy.data.objects):
    if q not in(o,arm): bpy.data.objects.remove(q,do_unlink=True)
bpy.ops.object.select_all(action='DESELECT');bpy.context.view_layer.objects.active=arm;arm.select_set(True)
arm.parent=None;bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
arm.name='Armature';bpy.ops.object.mode_set(mode='EDIT');eb=arm.data.edit_bones
for b in list(eb):
    if b.name.startswith('cl_'): eb.remove(b)
    else: b.use_connect=False
old={b.name:(b.head.copy(),b.tail.copy()) for b in eb}
W2=lambda v:Vector(v)
nxt={'pelvis':'spine_01','spine_01':'spine_02','spine_02':'spine_03','spine_03':'neck_01','neck_01':'Head','Head':'top'}
for s in'lr': nxt.update({'clavicle_'+s:'upperarm_'+s,'upperarm_'+s:'lowerarm_'+s,'lowerarm_'+s:'hand_'+s,'thigh_'+s:'calf_'+s,'calf_'+s:'foot_'+s,'foot_'+s:'ball_'+s})
for k,t in nxt.items(): eb[k].head=W2(J[k]);eb[k].tail=W2(J[t])
for s in'lr':
    h=W2(J['hand_'+s]);d=(W2(HT[s])-h);eb['hand_'+s].head=h;eb['hand_'+s].tail=h+d*.4
    b=eb['ball_'+s];b.head=W2(J['ball_'+s]);b.tail=b.head+(b.head-W2(J['foot_'+s]))*Vector((1,1,0))*.6
    oh=old['hand_'+s][0];od=old['middle_03_'+s][1]-oh;q=od.rotation_difference(d);k=d.length/od.length
    for bn,(a,b_) in old.items():
        if bn.endswith('_'+s) and bn.split('_')[0] in('index','middle','ring','pinky','thumb'):
            eb[bn].head=h+(q@(a-oh))*k;eb[bn].tail=h+(q@(b_-oh))*k
eb['root'].head=(0,0,0);eb['root'].tail=(0,0,.3)
def chain(name,parent,pts):
    p=eb[parent]
    for i in range(len(pts)-1):
        b=eb.new(f'{name}_{i}');b.head=W2(pts[i]);b.tail=W2(pts[i+1]);b.parent=p;p=b
    b=eb.new(f'{name}_tip');b.head=W2(pts[-1]);b.tail=W2(pts[-1])+(W2(pts[-1])-W2(pts[-2]))*.2;b.parent=p
    return np.array([list(map(float,q)) for q in pts])
NS=12;zs=[1.04,.83,.62,.41,.2];sk=[];sc0=J['pelvis'][:2]
sm=region=='skirt';ang=np.arctan2(y-sc0[1],x-sc0[0])
for i in range(NS):
    a=-math.pi+2*math.pi*i/NS;pts=[]
    for zz in zs:
        w=sm&(np.abs(z-max(zz,.32))<.07)&(np.abs((ang-a+math.pi)%(2*math.pi)-math.pi)<.42)
        r=np.median(np.hypot(x-sc0[0],y-sc0[1])[w]) if w.sum()>3 else (pts and math.hypot(pts[-1][0]-sc0[0],pts[-1][1]-sc0[1])*1.08 or .16)
        pts.append((sc0[0]+math.cos(a)*r,sc0[1]+math.sin(a)*r,zz))
    sk.append(chain(f'cl_skirt{i}','pelvis',pts))
hz=[1.66,1.5,1.34,1.18,1.04];hc=[]
for i,xx in enumerate((-.13,0,.13)):
    pts=[]
    for zz in hz:
        w=(region=='hair')&(np.abs(z-zz)<.06)&(np.abs(x-xx*(1 if zz<1.6 else .5))<.08)
        pts.append((xx*(1 if zz<1.6 else .45),float(np.median(y[w])) if w.sum()>2 else pts[-1][1],zz))
    hc.append(chain(f'cl_hair{i}','Head',pts))
sv={}
for s in'lr':
    w=region=='sleeve_'+s;pts=[]
    zb=z[w].min()
    for zz in np.linspace(1.25,zb+.03,5):
        q=w&(np.abs(z-zz)<.07);pts.append(V[q].mean(0)*[1,1,0]+[0,0,zz] if q.sum()>2 else pts[-1]-[0,0,.12])
    sv[s]=chain('cl_sleeve'+s.upper(),'upperarm_'+s,pts)
bpy.ops.object.mode_set(mode='OBJECT')
# --- weights
names=[b.name for b in arm.data.bones];ix={k:i for i,k in enumerate(names)};W=np.zeros((n,len(names)))
def add(m,b,w): W[m,ix[b]]+=(w[m] if hasattr(w,'__len__') else w)
def spine(m):
    ks=['pelvis','spine_01','spine_02','spine_03','neck_01','Head'];h=[J[k][2] for k in ks]
    lev=[0]+[ss(h[i]-.035,h[i]+.035,z) for i in range(1,6)]
    ff=1-ss(.066,.088,oy)   # the jaw belongs wholly to the head
    hj=1.64-.075*ff;wj=.035-.022*ff;lev[5]=ss(hj-wj,hj+wj,z);lev[4]=np.maximum(lev[4],lev[5])
    acc=np.ones(n)
    for i in range(6):
        up=lev[i+1] if i<5 else np.zeros(n);add(m,ks[i],acc*(1-up));acc=acc*up
def chw(m,name,pts,base,k=1.0):
    pz=pts[:,2];f=np.interp(-z,-pz,np.arange(len(pts)));w0=ss(0,.6,f) # blend from the parent
    add(m,base,(1-w0)*k)
    g=np.clip(f-.5,0,len(pts)-2);i0=np.floor(g).astype(int);fr=ss(0,1,g-i0);i1=np.minimum(i0+1,len(pts)-2)
    for j in range(len(pts)-1): add(m,f'{name}_{j}',w0*k*((i0==j)*(1-fr)+(i1==j)*fr))
spine(region=='torso');spine(region=='head')
for s,sg in(('l',1),('r',-1)):
    m=region=='arm_'+s;u,f,h=armd[s]
    e=ss(.07,-.07,z-J['lowerarm_'+s][2]) if False else 1-ss(J['lowerarm_'+s][2]-.05,J['lowerarm_'+s][2]+.05,z)
    wr=1-ss(J['hand_'+s][2]-.02,J['hand_'+s][2]+.03,z)
    add(m,'upperarm_'+s,1-e);add(m,'lowerarm_'+s,e*(1-wr));add(m,'hand_'+s,e*wr)
    # shoulder blend across the torso
    sh=(region=='torso')&(z>1.3)&(x*sg>.045);t=ss(.055,.16,x*sg)*ss(1.32,1.43,z)*ss(-.05,.02,y)
    W[sh]*=(1-t[sh])[:,None];add(sh,'clavicle_'+s,t*(1-ss(.1,.16,x*sg)*.6));add(sh,'upperarm_'+s,t*ss(.1,.16,x*sg)*.6)
    m=region=='sleeve_'+s;chw(m,'cl_sleeve'+s.upper(),sv[s],'upperarm_'+s)
    m=(region=='leg')&((x>0) if s=='l' else (x<0))
    kn=1-ss(.46,.58,z);an=1-ss(.10,.18,z);tdir=(J['ball_'+s]-J['foot_'+s])[:2];tdir/=np.linalg.norm(tdir)
    to=ss(-.02,.03,(V[:,:2]-J['ball_'+s][:2])@tdir)
    hp=ss(.83,.99,z)*.55;add(m,'thigh_'+s,(1-kn)*(1-hp));add(m,'pelvis',(1-kn)*hp);add(m,'calf_'+s,kn*(1-an));add(m,'foot_'+s,kn*an*(1-to));add(m,'ball_'+s,kn*an*to)
m=region=='skirt';fa=((ang+math.pi)/(2*math.pi)*NS)
for i in range(NS):
    d=np.abs((fa-i+NS/2)%NS-NS/2);k=np.clip(1-d,0,1);chw(m&(k>0),f'cl_skirt{i}',sk[i],'pelvis',k)
m=region=='hair';hx=x/np.where(z>1.6,.45,1.0);hk=np.clip((hx+.13)/.13,0,2)
for i in range(3): chw(m,f'cl_hair{i}',hc[i],'Head',np.clip(1-np.abs(hk-i),0,1))
W/=np.maximum(W.sum(1),1e-9)[:,None]
# soften within each region and across torso/arm/skirt seams, but never hair/sleeve/leg against others
grp=np.select([region=='hair',(region=='leg')&(z<.8),region=='sleeve_l',region=='sleeve_r',(region=='arm_l')&(z<1.25),(region=='arm_r')&(z<1.25)],[1,2,3,4,5,6],0)
ok=(grp[ed[:,0]]==grp[ed[:,1]])|(np.isin(grp[ed],[3,5,0]).all(1)&(z[ed].min(1)>1.1))|(np.isin(grp[ed],[4,6,0]).all(1)&(z[ed].min(1)>1.1))|(np.isin(grp[ed],[0,1]).all(1)&(z[ed].min(1)>1.6))
E2=ed[ok]
for _ in range(30):
    A=W.copy();k=np.ones(n);np.add.at(A,E2[:,0],W[E2[:,1]]);np.add.at(A,E2[:,1],W[E2[:,0]]);np.add.at(k,E2[:,0],1);np.add.at(k,E2[:,1],1);W=A/k[:,None]
o4=np.argsort(-W,1)[:,:4];K=np.zeros_like(W);np.put_along_axis(K,o4,np.take_along_axis(W,o4,1),1);W=K/K.sum(1)[:,None]
for j,nm in enumerate(names):
    g=o.vertex_groups.new(name=nm)
    for i in np.nonzero(W[:,j]>.004)[0]: g.add([int(i)],float(W[i,j]),'REPLACE')
print('weights ok')
# region debug colours
ca=me.color_attributes.new('region','BYTE_COLOR','POINT');pal={'torso':(.8,.2,.2),'skirt':(.2,.3,.9),'hair':(.05,.05,.05),'head':(1,.8,.5),'leg':(.1,.8,.1),'arm_l':(1,.6,0),'arm_r':(1,.9,0),'sleeve_l':(.7,0,.8),'sleeve_r':(0,.8,.8)}
for i in range(n): ca.data[i].color=(*pal[region[i]],1)
kg=o.vertex_groups.new(name='keep')
facev=(oz>1.55)&(oz<1.79)&(oy<.115)&(np.abs(ox-.055)<.09);handv=(armd['l'][2]<.07)|(armd['r'][2]<.07)
kg.add([int(i) for i in np.nonzero(facev)[0]],1.0,'REPLACE');kg.add([int(i) for i in np.nonzero(handv&~facev&(z<.96))[0]],.3,'REPLACE')
# cut the fused bridges between parts that move apart
import bmesh
bm=bmesh.new();bm.from_mesh(me);bm.verts.ensure_lookup_table()
g2=np.select([(region=='hair')&(z<1.60),(region=='leg')&(z<.76),(region=='sleeve_l')&(z<1.2),(region=='sleeve_r')&(z<1.2),(region=='arm_l')&(z<1.16),(region=='arm_r')&(z<1.16),(region=='skirt')],[1,2,3,4,5,6,7],0)
body7={0,7}
kill=[f for f in bm.faces if (lambda q:len(q)>1 and not q<=body7 and not (q=={0,1} and min(v.co.z for v in f.verts)>1.52) and not(q<={0,3}) and not(q<={0,4}) and not(q<={0,5}) and not(q<={0,6}))({int(g2[v.index]) for v in f.verts})]
print('bridges cut',len(kill),'of',len(bm.faces));bmesh.ops.delete(bm,geom=kill,context='FACES');
bm.verts.ensure_lookup_table();seen=set();junk=[]
for v in bm.verts:
    if v.index in seen: continue
    st=[v];seen.add(v.index);k=[v]
    while st:
        q=st.pop()
        for e in q.link_edges:
            w=e.other_vert(q)
            if w.index not in seen: seen.add(w.index);st.append(w);k.append(w)
    if len(k)<150: junk+=k
print('loose bits removed',len(junk));bmesh.ops.delete(bm,geom=junk,context='VERTS');bm.to_mesh(me);bm.free()
o.parent=arm;md=o.modifiers.new('Armature','ARMATURE');md.object=arm
# straighten the head: body was turned 21 deg, head faced front
bpy.context.view_layer.objects.active=arm
bpy.ops.object.mode_set(mode='POSE')
for bn,a in(('neck_01',7),('Head',13)):
    pb=arm.pose.bones[bn];M=pb.matrix.copy();h=M.to_translation();pb.matrix=Matrix.Translation(h)@Matrix.Rotation(math.radians(a),4,'Z')@Matrix.Translation(-h)@M;bpy.context.view_layer.update()
bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier='Armature')
bpy.context.view_layer.objects.active=arm;bpy.ops.object.mode_set(mode='POSE');bpy.ops.pose.armature_apply();bpy.ops.object.mode_set(mode='OBJECT')
md=o.modifiers.new('Armature','ARMATURE');md.object=arm

import os as _o
def fv():
    q=np.empty(len(me.vertices)*3);me.vertices.foreach_get('co',q);a,b,c_=q.reshape(-1,3).T;return int(((c_>1.585)&(c_<1.76)&(b<-.06)&(abs(a)<.085)).sum())
o.modifiers.remove(md);bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
me.calc_loop_triangles();dm=o.modifiers.new('d','DECIMATE');dm.ratio=45000/len(me.loop_triangles);dm.vertex_group='keep';dm.invert_vertex_group=True;dm.vertex_group_factor=float(_o.environ.get('VF','.02'));dm.use_collapse_triangulate=True
bpy.ops.object.modifier_apply(modifier='d');me.calc_loop_triangles();print('FINAL tris',len(me.loop_triangles),'face verts',fv())
o.vertex_groups.remove(o.vertex_groups['keep']);bpy.ops.object.vertex_group_limit_total(limit=4);bpy.ops.object.vertex_group_normalize_all(lock_active=False)
md=o.modifiers.new('Armature','ARMATURE');md.object=arm
for q in me.polygons: q.use_smooth=True
bpy.ops.wm.save_as_mainfile(filepath=S+f"mcf_rig{_o.environ.get('TAG','')}.blend")
sc=bpy.context.scene;cam=bpy.data.objects.new('c',bpy.data.cameras.new('c'));sc.collection.objects.link(cam);sc.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=2
sc.render.engine='BLENDER_WORKBENCH';sc.view_settings.view_transform='Standard';sc.render.resolution_x=sc.render.resolution_y=900
arm.hide_render=True
for mode in('VERTEX','TEXTURE'):
    sc.display.shading.color_type=mode
    sc.render.film_transparent=True
    for nm,d in(('f',(0,-1,0)),('s',(1,0,0)),('b',(0,1,0)),('r',(-1,0,0))):
        d=Vector(d);cam.location=Vector((0,0,.95))+d*5;cam.rotation_euler=d.to_track_quat('Z','Y').to_euler();sc.render.filepath=S+f"Rf{_o.environ.get('TAG','')}_{mode}_{nm}.png";bpy.ops.render.render(write_still=True)
