# The six path heroes (Meshy "character_ue5_mannequin.fbx", 25k triangles, already skinned) -> the game's skeleton with cl_* cloth chains.
#   blender -b --factory-startup -P rig_paths.py -- <key> <character.fbx> <texture.png> <out folder>     key: fr fb fd mr mb md
# Body and finger weights are Meshy's own; skirts, coats and the men's ponytail are cut loose and hung on chains.
import bpy,sys,os,math,numpy as np,bmesh
from mathutils import Vector,Matrix
from mathutils.bvhtree import BVHTree
k,FBX,TEX,OUT=sys.argv[-4:];os.makedirs(OUT+'/tex',exist_ok=True)
ID={'fr':'mc_righteous_f','fb':'mc_beast_f','fd':'mc_demonic_f','mr':'mc_righteous','mb':'mc_beast','md':'mc_demonic'}[k];GAME=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')
# belt line, hem, thickest a trouser leg may be compared with the fighters', height scale
BELT,HEM,FAT,sc={'fr':(1.04,.655,1.15,.96),'fb':(1.02,.65,1.2,.96),'fd':(1.05,.655,1.15,.96),'mr':(1.07,.53,1.35,1),'mb':(1.05,.60,1.4,1),'md':(1.07,.53,1.35,1)}[k]
man=k[0]=='m';CAP=BELT-(.24 if man else .10)     # above this everything outside the belt hangs with the coat
def ss(a,b,t): t=np.clip((t-a)/(b-a),0,1);return t*t*(3-2*t)
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.fbx(filepath=FBX)
src=[o for o in bpy.data.objects if o.type=='ARMATURE'][0];o=[q for q in bpy.data.objects if q.type=='MESH'][0]
J={b.name:np.array(src.matrix_world@b.head_local) for b in src.data.bones};PA={b.name:b.parent.name if b.parent else None for b in src.data.bones}
mw=o.matrix_world.copy();o.parent=None;o.modifiers.clear();o.matrix_world=Matrix.Identity(4);o.data.transform(mw);me=o.data
if me.has_custom_normals:
    bpy.context.view_layer.objects.active=o;bpy.ops.mesh.customdata_custom_splitnormals_clear()
bm=bmesh.new();bm.from_mesh(me);n0=len(bm.verts);bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=2e-5);bm.to_mesh(me);bm.free()
n=len(me.vertices);V=np.empty(n*3);me.vertices.foreach_get('co',V);V=V.reshape(-1,3);x,y,z=V.T
ed=np.empty(len(me.edges)*2,int);me.edges.foreach_get('vertices',ed);ed=ed.reshape(-1,2);print('welded',n0,'->',n)
adj=[[] for _ in range(n)]
for a,b in ed: adj[a].append(b);adj[b].append(a)
gn=[g.name for g in o.vertex_groups];M=np.zeros((n,len(gn)))
for v in me.vertices:
    for g in v.groups: M[v.index,g.group]=g.weight
extra=[i for i,g in enumerate(gn) if g.startswith('Bone')]
# ---- regions: which vertices are skirt, which are the leg under it
def seg(P,a,b):
    t=np.clip(((P-a)@(b-a))/((b-a)@(b-a)),0,1);return np.linalg.norm(P-(a+t[:,None]*(b-a)),axis=1),t
gi={g:i for i,g in enumerate(gn)};ARM=('upperarm','lowerarm','hand','thumb','index','middle','ring','pinky')
def real(g):
    while g and g.startswith('Bone'): g=PA[g]
    return g
armw=sum(M[:,i] for i,g in enumerate(gn) if real(g).split('_')[0] in ARM)
hand=(np.abs(x)>.33)&(armw>.3)|(armw>.6)
def axis(s,zz):
    a,b,c=J['thigh_'+s],J['calf_'+s],J['foot_'+s]
    if zz>b[2]: t=(a[2]-zz)/(a[2]-b[2]);return a+(b-a)*t
    t=(b[2]-zz)/(b[2]-c[2]);return b+(c-b)*t
LR=([.0,.3,.42,.5,.6,.75,.95],[.13,.105,.118,.105,.10,.105,.115] if man else [.13,.095,.085,.085,.088,.098,.115])
me.calc_loop_triangles();bv=BVHTree.FromPolygons([tuple(p) for p in V],[tuple(t.vertices) for t in me.loop_triangles])
reg=np.full(n,'',object);reg[hand]='arm';reg[(z<HEM)&~hand]='leg';reg[(z>=BELT)&~hand]='torso'
free=reg=='';ld=np.array([np.linalg.norm(V[i]-axis('l' if x[i]>0 else 'r',z[i])) for i in range(n)])/np.interp(z,*LR)
for i in np.nonzero(free)[0]:
    s='l' if x[i]>0 else 'r';see=0
    for dz in(0,.03,-.03):
        c=axis(s,z[i]+dz);d=V[i]-c;L=np.linalg.norm(d)
        if L<1e-6: see=1;break
        h=bv.ray_cast(Vector(c),Vector(d/L))
        if h[3] is not None and h[3]>=L-.003: see=1
    reg[i]='leg' if see and z[i]<CAP and ld[i]<np.interp(z[i],[.66,.76],[FAT,min(FAT,1.08)]) else 'skirt'
for _ in range(6):
    new=reg.copy()
    for i in np.nonzero(free)[0]:
        q=[reg[j] for j in adj[i] if reg[j] in('leg','skirt')]
        if q:
            c=max(set(q),key=q.count)
            if q.count(c)>.6*len(q): new[i]=c
    reg=new
# a leg must reach down past the hem and a skirt must hang from the belt: islands that don't join what surrounds them
for rounds in range(3):
    seen=np.zeros(n,bool)
    for i in np.nonzero(free)[0]:
        if seen[i]: continue
        st=[i];seen[i]=True;isl=[i];ok=False
        while st:
            a=st.pop()
            for b in adj[a]:
                if reg[b]==reg[i] and free[b]:
                    if not seen[b]: seen[b]=True;st.append(b);isl.append(b)
                elif reg[b]==('leg' if reg[i]=='leg' else 'torso'): ok=True
        if not ok or len(isl)<25: reg[isl]='skirt' if reg[i]=='leg' else 'leg'
if man:
    tail=(z>1.42)&(y>np.interp(z,[1.42,1.5,1.55,1.6,1.65,1.75,1.84],[.17,.16,.145,.125,.115,.115,.10]))&(np.abs(x)<.12);reg[tail]='hair'
print(ID,{r:int((reg==r).sum()) for r in sorted(set(reg))})
# ---- armature: the game's bones at Meshy's joints
bpy.ops.import_scene.gltf(filepath=GAME+'/assets/chars/mh/hero_m.gltf');arm=[a for a in bpy.data.objects if a.type=='ARMATURE' and a is not src][0]
for q in list(bpy.data.objects):
    if q not in(o,arm): bpy.data.objects.remove(q,do_unlink=True)
bpy.ops.object.select_all(action='DESELECT');bpy.context.view_layer.objects.active=arm;arm.select_set(True);arm.parent=None;bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
bpy.ops.object.mode_set(mode='EDIT');eb=arm.data.edit_bones
for b in list(eb):
    if b.name.startswith('cl_'): eb.remove(b)
    else: b.use_connect=False
for q in'lr': J['ball_'+q][2]=J['foot_'+q][2]      # toe joint level with the ankle, as the game's foot clips expect
J['Head']=J['head'];J['top']=np.array([0,J['head'][1],1.85])
nxt={'pelvis':'spine_01','spine_01':'spine_02','spine_02':'spine_03','spine_03':'neck_01','neck_01':'Head','Head':'top'}
for s in'lr': nxt.update({'clavicle_'+s:'upperarm_'+s,'upperarm_'+s:'lowerarm_'+s,'lowerarm_'+s:'hand_'+s,'hand_'+s:'middle_01_'+s,'thigh_'+s:'calf_'+s,'calf_'+s:'foot_'+s,'foot_'+s:'ball_'+s})
for f in('thumb','index','middle','ring','pinky'):
    for s in'lr':
        for i in(1,2): nxt[f'{f}_0{i}_{s}']=f'{f}_0{i+1}_{s}'
        a,b=J[f'{f}_02_{s}'],J[f'{f}_03_{s}'];J[f'{f}_04_{s}']=b+(b-a)*.8;nxt[f'{f}_03_{s}']=f'{f}_04_{s}'
for a,t in nxt.items(): eb[a].head=Vector(J[a]);eb[a].tail=Vector(J[t])
for s in'lr':
    b=eb['ball_'+s];b.head=Vector((*J['ball_'+s][:2],J['ball_'+s][2]));b.tail=b.head+Vector((*(J['ball_'+s]-J['foot_'+s])[:2],0))*.6
eb['root'].head=(0,0,0);eb['root'].tail=(0,0,.3)
print('unplaced',[b.name for b in eb if b.name not in nxt and b.name not in('root','ball_l','ball_r')])
def chain(name,parent,pts):
    p=eb[parent]
    for i in range(len(pts)-1):
        b=eb.new(f'{name}_{i}');b.head=Vector(pts[i]);b.tail=Vector(pts[i+1]);b.parent=p;p=b
    b=eb.new(f'{name}_tip');b.head=Vector(pts[-1]);b.tail=Vector(pts[-1])+(Vector(pts[-1])-Vector(pts[-2]))*.2;b.parent=p
    return np.array([list(map(float,q)) for q in pts])
NS=12;c0=J['pelvis'][:2];ang=np.arctan2(y-c0[1],x-c0[0]);rr=np.hypot(x-c0[0],y-c0[1]);sk=[];zs=np.linspace(BELT-.01,HEM+.03,5)
for i in range(NS):
    a=-math.pi+2*math.pi*i/NS;pts=[]
    for j,zz in enumerate(zs):
        w=((reg=='skirt')|((reg=='torso')&(j==0)))&(np.abs(z-zz)<.06)&(np.abs((ang-a+math.pi)%(2*math.pi)-math.pi)<.3)
        r=np.percentile(rr[w],70) if w.sum()>3 else (math.hypot(pts[-1][0]-c0[0],pts[-1][1]-c0[1])*1.08 if pts else .15);pts.append((c0[0]+math.cos(a)*r,c0[1]+math.sin(a)*r,zz))
    sk.append(chain(f'cl_skirt{i}','pelvis',pts))
hc=None
if man:
    w=reg=='hair';pts=[(0,.05,1.84)]
    for zz in(1.76,1.68,1.60,1.52):
        q=w&(np.abs(z-zz)<.04);pts.append((float(np.median(x[q])),float(np.median(y[q])),zz) if q.sum()>3 else (pts[-1][0],pts[-1][1],zz))
    hc=chain('cl_hair0','Head',pts);print('tail',np.round(hc,2).tolist())
bpy.ops.object.mode_set(mode='OBJECT')
# ---- weights
names=[b.name for b in arm.data.bones];ix={a:i for i,a in enumerate(names)};W=np.zeros((n,len(names)))
for i,g in enumerate(gn):
    q=g
    while q and q.startswith('Bone'): q=PA[q]
    W[:,ix['Head' if q=='head' else q]]+=M[:,i]
W/=np.maximum(W.sum(1),1e-9)[:,None]
def move(m,frm,to,share):
    for f in frm: d=W[:,ix[f]]*share*m;W[:,ix[f]]-=d;W[:,ix[to]]+=d
for s,g in(('l',1),('r',-1)):
    q='r' if s=='l' else 'l';m=(reg=='leg')&(x*g>0);side=ss(0,.04,x*g)
    for b in('thigh_','calf_','foot_','ball_'): move(m,[b+q],b+s,side)                # each leg answers to its own bones
    dn=1-ss(J['thigh_'+s][2]-.20,J['thigh_'+s][2]-.04,z);move(m,['pelvis','spine_01','spine_02'],'thigh_'+s,dn)
low=(reg=='torso');move(low,['thigh_l','thigh_r'],'pelvis',ss(BELT-.02,BELT+.05,z))
if man: W[reg=='hair']=0
def chw(m,name,pts,base,kk,param):
    w0=ss(0,.7,param);W[m,ix[base]]+=((1-w0)*kk)[m];gq=np.clip(param-.5,0,len(pts)-2);i0=np.floor(gq).astype(int);fr=ss(0,1,gq-i0);i1=np.minimum(i0+1,len(pts)-2)
    for j in range(len(pts)-1): W[m,ix[f'{name}_{j}']]+=(w0*kk*((i0==j)*(1-fr)+(i1==j)*fr))[m]
m=reg=='skirt';W[m]=0;fa=(ang+math.pi)/(2*math.pi)*NS;par=np.interp(-z,-zs,np.arange(5))
for i in range(NS):
    d=np.abs((fa-i+NS/2)%NS-NS/2);q=np.clip(1-d,0,1);chw(m&(q>0),f'cl_skirt{i}',sk[i],'pelvis',q,par)
if hc is not None:
    best=np.full(n,1e9);pr=np.zeros(n)
    for i in range(4): d,t=seg(V,hc[i],hc[i+1]);b=d<best;best=np.where(b,d,best);pr=np.where(b,i+t,pr)
    pr=np.where((y<.1)&(z>1.8),0,pr);chw(reg=='hair','cl_hair0',hc,'Head',np.ones(n),pr)
W/=np.maximum(W.sum(1),1e-9)[:,None]
R0=W.copy();e2=ed[(reg[ed[:,0]]==reg[ed[:,1]])|np.isin(reg[ed],['torso','skirt']).all(1)|np.isin(reg[ed],['torso','hair']).all(1)|(np.isin(reg[ed],['leg','skirt']).all(1)&(z[ed].min(1)>CAP-.06))]
for _ in range(4):
    Q=W.copy();c=np.ones(n);np.add.at(Q,e2[:,0],W[e2[:,1]]);np.add.at(Q,e2[:,1],W[e2[:,0]]);np.add.at(c,e2[:,0],1);np.add.at(c,e2[:,1],1);W=Q/c[:,None]
keep=(reg=='arm')|((reg=='torso')&(z>BELT+.12)&(y<.09));W[keep]=R0[keep]       # Meshy's own weights stay as they are above the belt
o4=np.argsort(-W,1)[:,:4];K=np.zeros_like(W);np.put_along_axis(K,o4,np.take_along_axis(W,o4,1),1);W=K/K.sum(1)[:,None]
o.vertex_groups.clear()
for j,nm in enumerate(names):
    g=o.vertex_groups.new(name=nm)
    for i in np.nonzero(W[:,j]>.004)[0]: g.add([int(i)],float(W[i,j]),'REPLACE')
at=me.attributes.new('reg','INT','POINT');cod={'torso':0,'skirt':1,'hair':2,'leg':3,'arm':4}
for i in range(n): at.data[i].value=cod[reg[i]]
bm=bmesh.new();bm.from_mesh(me);bm.verts.ensure_lookup_table()
def bad(f):
    q={reg[v.index] for v in f.verts};zt=max(v.co.z for v in f.verts)
    return (q>={'leg','skirt'} and zt<CAP-.04) or (q>={'hair','torso'} and zt<1.70)
kill=[f for f in bm.faces if bad(f)];print('bridges cut',len(kill));bmesh.ops.delete(bm,geom=kill,context='FACES');bm.to_mesh(me);bm.free()
for p in me.polygons: p.use_smooth=True
if sc!=1: Kx=Matrix.Scale(sc,4);me.transform(Kx);arm.data.transform(Kx)
o.name='body';o.parent=arm;md=o.modifiers.new('Armature','ARMATURE');md.object=arm
# legs straight down, so the game's animations don't come out bow-legged
bpy.ops.object.select_all(action='DESELECT');bpy.context.view_layer.objects.active=arm;arm.select_set(True);bpy.ops.object.mode_set(mode='POSE')
for sd in'lr':
    for a_,b_ in(('thigh_','calf_'),('calf_','foot_')):
        pb=arm.pose.bones[a_+sd];h=pb.head.copy();d=arm.pose.bones[b_+sd].head-h;q=d.rotation_difference(Vector((0,0,-1)));pb.matrix=Matrix.Translation(h)@q.to_matrix().to_4x4()@Matrix.Translation(-h)@pb.matrix;bpy.context.view_layer.update()
    pb=arm.pose.bones['foot_'+sd];h=pb.head.copy();d=arm.pose.bones['ball_'+sd].head-h;e=math.hypot(d.x,d.y);want=Vector((0,-e,0));flat=Vector((d.x,d.y,0));q=flat.rotation_difference(want)
    pb.matrix=Matrix.Translation(h)@q.to_matrix().to_4x4()@Matrix.Translation(-h)@Matrix.Translation(h)@Matrix.Translation(-h)@pb.matrix;bpy.context.view_layer.update()
bpy.ops.object.mode_set(mode='OBJECT');bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier='Armature')
bpy.context.view_layer.objects.active=arm;bpy.ops.object.mode_set(mode='POSE');bpy.ops.pose.armature_apply();bpy.ops.object.mode_set(mode='OBJECT')
low=min(v.co.z for v in me.vertices);print('sole',round(low,3));Tm=Matrix.Translation((0,0,-low));me.transform(Tm);arm.data.transform(Tm);md=o.modifiers.new('Armature','ARMATURE');md.object=arm
# region check: red torso, blue skirt, purple hair, green leg, orange arm
ca=me.color_attributes.new('region','BYTE_COLOR','POINT');pal=[(.8,.2,.2),(.2,.3,.9),(.9,.1,.9),(.1,.8,.1),(1,.6,0)];rv=me.attributes['reg']
for i in range(len(me.vertices)): ca.data[i].color=(*pal[rv.data[i].value],1)
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c'));sce=bpy.context.scene;sce.collection.objects.link(cam);sce.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=2
sce.render.engine='BLENDER_WORKBENCH';sce.display.shading.color_type='VERTEX';sce.render.resolution_x=600;sce.render.resolution_y=900
for i,d in enumerate(((0,-1,0),(1,0,0),(0,1,0),(.3,-.5,-1))):
    d=Vector(d).normalized();cam.location=Vector((0,0,.95))+d*5;cam.rotation_euler=d.to_track_quat('Z','Y').to_euler();sce.render.filepath=OUT+f'/reg_{k}{i}.png';bpy.ops.render.render(write_still=True)
bpy.data.objects.remove(cam);me.color_attributes.remove(ca);me.attributes.remove(me.attributes['reg'])
im=bpy.data.images.load(TEX);im.scale(2048,2048);dst=OUT+f'/tex/{ID}_diffuse.png';im.filepath_raw=dst;im.file_format='PNG';im.save();im2=bpy.data.images.load(dst)
mt=bpy.data.materials.new(ID+'.body');mt.use_nodes=True;t=mt.node_tree.nodes.new('ShaderNodeTexImage');t.image=im2;b=[q for q in mt.node_tree.nodes if q.type=='BSDF_PRINCIPLED'][0];mt.node_tree.links.new(t.outputs[0],b.inputs['Base Color']);b.inputs['Roughness'].default_value=1
me.materials.clear();me.materials.append(mt);arm.name=ID;me.calc_loop_triangles();print('TRIS',len(me.loop_triangles))
bpy.ops.wm.save_as_mainfile(filepath=OUT+f'/{ID}.blend')
bpy.ops.export_scene.gltf(filepath=OUT+f'/{ID}.gltf',export_format='GLTF_SEPARATE',export_texture_dir='tex',export_animations=False,export_skins=True,export_yup=True,export_tangents=True)
