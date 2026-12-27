# blender -b --factory-startup -P foxrig.py -- <id> ... : m4/<id>.glb on the game fox's skeleton with its three clips -> rigged/nc_<id>.glb
# The matriarch's extra tails: every tail gets its own chain of three bones that swings with the first.
import bpy,sys,os,math,numpy as np,bmesh
from mathutils import Vector,Matrix
from mathutils.kdtree import KDTree
W=os.path.expanduser('~/Projects/ncp-cast-work');FOX=os.path.expanduser('~/Projects/nine-cloud-peak/assets/chars/Fox.glb');ss=lambda a,b,t:(lambda q:q*q*(3-2*q))(np.clip((t-a)/(b-a),0,1))
def pts(o): return np.array([o.matrix_world@v.co for v in o.data.vertices])
def run(ID):
    bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=FOX);arm=[a for a in bpy.data.objects if a.type=='ARMATURE'][0];old=bpy.data.objects['fox'];[bpy.data.objects.remove(o,do_unlink=True) for o in list(bpy.data.objects) if o.name.startswith('Icosphere')]
    F=pts(old);have=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=W+f'/m4/{ID}.glb');o=[q for q in bpy.data.objects if q not in have and q.type=='MESH'][0];IMG=[i for i in bpy.data.images if i.size[0]>=1024][-1]
    V=pts(o);o.parent=None;o.matrix_world=Matrix.Identity(4);V=np.stack([-V[:,1],V[:,0],V[:,2]],1)        # nose towards -y like the old one
    # paws and back decide the size: the old fox's four paws under the new one's
    def paws(P,h): m=P[:,2]<P[:,2].min()+.035*h;y=P[m,1];c=np.median(y);return y[y<(y.min()+y.max())/2].mean(),y[y>(y.min()+y.max())/2].mean(),np.ptp(P[m,0])
    hF=F[:,2].max()-F[:,2].min();body=lambda P,a,b:P[(P[:,1]>a+.25*(b-a))&(P[:,1]<a+.75*(b-a)),2].max()
    a,b,_=paws(F,hF);c,d,_=paws(V,np.ptp(V[:,2]));sy=(b-a)/(d-c);zb=body(V,c,d)-V[:,2].min();sz=(body(F,a,b)-F[:,2].min())/zb;s=(sy*sz)**.5;sy=(sy+s)/2;sz=(sz+s)/2;sx=(sy+sz)/2
    cx=np.median(V[(V[:,1]>c)&(V[:,1]<d),0]);V=np.stack([(V[:,0]-cx)*sx,(V[:,1]-c)*sy+a,(V[:,2]-V[:,2].min())*sz+F[:,2].min()],1);me=o.data;me.vertices.foreach_set('co',V.ravel());me.update()
    if me.has_custom_normals: bpy.context.view_layer.objects.active=o;bpy.ops.mesh.customdata_custom_splitnormals_clear()
    # corners that share a spot along the paint's seams are one point to the bones, or the seams open when it moves
    _,first,weld=np.unique(np.round(V,2),axis=0,return_index=True,return_inverse=True);weld=weld.ravel();nall=len(V);V=V[first]
    n=len(V);names=[g.name for g in old.vertex_groups];bn=[q.name for q in arm.data.bones];K=np.zeros((len(F),len(bn)))
    for v in old.data.vertices:
        for g in v.groups: K[v.index,bn.index(names[g.group])]=g.weight
    # nearest skin of the old fox lends its weights; left legs only to left legs
    Wt=np.zeros((n,len(bn)));kd=KDTree(len(F));[kd.insert(p,i) for i,p in enumerate(F)];kd.balance()
    for i in range(n):
        q=[e for e in kd.find_n(V[i],14) if V[i,2]>26 or F[e[1],0]*V[i,0]>=0][:6] or kd.find_n(V[i],6);w=np.array([1/(e[2]+1.)**2 for e in q]);Wt[i]=(K[[e[1] for e in q]]*w[:,None]).sum(0)/w.sum()
    ed=weld[np.array([e.vertices[:] for e in me.edges])];ed=ed[ed[:,0]!=ed[:,1]];B={q.name:np.array(arm.matrix_world@q.head_local) for q in arm.data.bones};T=[q for q in bn if 'Tail' in q];ti=[bn.index(q) for q in T];hip=bn.index('b_Hip_01');rump=B[T[0]][1]
    def seg(a,b): ab=b-a;t=np.clip(((V-a)@ab)/(ab@ab),0,1);return np.linalg.norm(V-(a+t[:,None]*ab),axis=1)
    side=lambda q:np.minimum.reduce([seg(B[a],B[b]) for a,b in q]);hind=side([(f'b_{S}Leg02_{a}',f'b_{S}Foot01_{b}') for S,a,b in(('Left','016','017'),('Right','020','021'))]+[(f'b_{S}Foot01_{a}',f'b_{S}Foot02_{b}') for S,a,b in(('Left','017','018'),('Right','021','022'))])
    leg=(hind<6.2)&(V[:,2]<32);tail=(V[:,1]>rump+2)&(V[:,2]>9)&~leg&~((V[:,2]<30)&(V[:,1]<rump+4)&(hind<9));Wt[:,ti]*=(~tail)[:,None];extra=[]
    def grow(m,root,chain):   # along the tail: how far each point is from its root decides which bone holds it
        d=np.linalg.norm(V-root,axis=1)*m;L=np.percentile(d[m],98);t=np.clip(d/L,0,1);Wt[m]=0;g=np.clip(t*3-.35,0,2);i0=np.floor(g).astype(int);fr=ss(0,1,g-i0);i1=np.minimum(i0+1,2);w0=ss(0,.16,t);Wt[m,hip]=(1-w0)[m]
        for j,q in enumerate(chain): Wt[m,q]+=(w0*((i0==j)*(1-fr)+(i1==j)*fr))[m]
    root=B[T[0]]
    if ID!='foxqueen': grow(tail,root,ti)
    else:
        # nine tails: the points far from the root fall into bundles by direction
        far=np.nonzero(tail&(np.linalg.norm(V-root,axis=1)>34))[0];u=(V[far]-root);u/=np.linalg.norm(u,axis=1)[:,None];rng=np.random.default_rng(3);best=None
        for _ in range(40):
            C=u[rng.choice(len(u),1)]
            while len(C)<9: d=np.maximum(1-(u@C.T).max(1),0);C=np.concatenate([C,u[rng.choice(len(u),1,p=d/d.sum())]])
            for _ in range(25): l=(u@C.T).argmax(1);C=np.array([u[l==k].mean(0) if (l==k).any() else C[k] for k in range(9)]);C/=np.linalg.norm(C,axis=1)[:,None]
            e=(u@C.T).max(1).sum()
            if best is None or e>best[0]: best=(e,C)
        C=best[1];al=np.nonzero(tail)[0];w=V[al]-root;w/=np.maximum(np.linalg.norm(w,axis=1),1e-6)[:,None];l=(w@C.T).argmax(1);bpy.context.view_layer.objects.active=arm;bpy.ops.object.mode_set(mode='EDIT');inv=arm.matrix_world.inverted()
        for k in range(9):
            L=np.percentile(np.linalg.norm(V[al[l==k]]-root,axis=1),97);p=arm.data.edit_bones['b_Hip_01']
            for j in range(3): b=arm.data.edit_bones.new(f'tail{k}_{j}');b.head=inv@Vector(root+C[k]*L*(.08+j*.31));b.tail=inv@Vector(root+C[k]*L*(.08+(j+1)*.31));b.parent=p;p=b;extra.append((b.name,k,j))
        bpy.ops.object.mode_set(mode='OBJECT');Wt=np.concatenate([Wt,np.zeros((n,27))],1);bn=bn+[e[0] for e in extra]
        # where two tails grow together they share their hold softly, so that nothing is pulled apart
        c_=w@C.T;a_=np.exp((c_-c_.max(1)[:,None])/.035);a_/=a_.sum(1)[:,None];dist=np.linalg.norm(V[al]-root,axis=1);Wt[al]=0
        for k in range(9):
            L=np.percentile(dist[l==k],97);t=np.clip(dist/L,0,1);g=np.clip(t*3-.35,0,2);i0=np.floor(g).astype(int);fr=ss(0,1,g-i0);i1=np.minimum(i0+1,2);w0=ss(0,.16,t);Wt[al,hip]+=a_[:,k]*(1-w0)
            for j in range(3): Wt[al,bn.index(f'tail{k}_{j}')]+=a_[:,k]*w0*((i0==j)*(1-fr)+(i1==j)*fr)
        wave=C@np.array([.30,.0,.18])
    Wt/=np.maximum(Wt.sum(1),1e-9)[:,None]
    kv=KDTree(n);[kv.insert(p,i) for i,p in enumerate(V)];kv.balance()
    near=[[e[1] for e in kv.find_range(V[i],2.6) if tail[e[1]]==tail[i] and leg[e[1]]==leg[i]] for i in range(n)]
    for _ in range(2): Wt=np.array([Wt[q].mean(0) for q in near])      # neighbours in space move alike, whether or not a surface joins them
    o4=np.argsort(-Wt,1)[:,:4];K2=np.zeros_like(Wt);np.put_along_axis(K2,o4,np.take_along_axis(Wt,o4,1),1);Wt=(K2/K2.sum(1)[:,None])[weld];o.vertex_groups.clear()
    for j,q in enumerate(bn):
        g=o.vertex_groups.new(name=q)
        for i in np.nonzero(Wt[:,j]>.004)[0]: g.add([int(i)],float(Wt[i,j]),'REPLACE')
    # the extra tails sway: slow and wide when standing, streaming when running
    if extra:
        for act,amp,turns in(('Survey',.13,2),('Walk',.12,1),('Run',.16,1)):
            A=bpy.data.actions[act];f0,f1=A.frame_range;arm.animation_data_create();arm.animation_data.action=A
            try: arm.animation_data.action_slot=A.slots[0]
            except Exception: pass
            for name,k,j in extra:
                pb=arm.pose.bones[name];pb.rotation_mode='QUATERNION'
                for s_ in range(9):
                    f=f0+(f1-f0)*s_/8*1.;ph=2*math.pi*(turns*s_/8+wave[k]-j*.14);from_=Matrix.Rotation(math.sin(ph)*amp*(1+.5*j),4,'X')@Matrix.Rotation(math.cos(ph+.9)*amp*.8*(1+.5*j),4,'Z');pb.rotation_quaternion=from_.to_quaternion();pb.keyframe_insert('rotation_quaternion',frame=f)
    bpy.data.objects.remove(old,do_unlink=True)
    for p in me.polygons: p.use_smooth=True
    o.name='fox';o.parent=arm;o.matrix_parent_inverse=arm.matrix_world.inverted();md=o.modifiers.new('Armature','ARMATURE');md.object=arm;os.makedirs(W+'/rigged',exist_ok=True)
    for i in list(bpy.data.images):
        if i!=IMG: bpy.data.images.remove(i)
    bpy.ops.export_scene.gltf(filepath=W+f'/rigged/nc_{ID}.glb',export_format='GLB',export_animations=True,export_animation_mode='ACTIONS',export_skins=True,export_yup=True);print('FOX',ID,'scale',round(sx,1),round(sy,1),round(sz,1),'size',np.ptp(V,axis=0).round(0),'tail points',int(tail.sum()),'actions',[a.name for a in bpy.data.actions],os.path.getsize(W+f'/rigged/nc_{ID}.glb')//1024,'KB')
for i in sys.argv[sys.argv.index('--')+1:]: run(i)
