# blender -b -P joints.py : the heroes' joints, meshes and weights in one file each -> rig/<hero>.npz
import bpy,os,numpy as np
W=os.path.expanduser('~/Projects/ncp-cast-work');G=os.path.expanduser('~/Projects/nine-cloud-peak/assets/chars/mh/');os.makedirs(W+'/rig',exist_ok=True)
for h in('fighter','righteous','demonic','beast','fighter_f','righteous_f','demonic_f','beast_f'):
    bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=G+f'mc_{h}.gltf');arm=[a for a in bpy.data.objects if a.type=='ARMATURE'][0];o=max([q for q in bpy.data.objects if q.type=='MESH'],key=lambda q:len(q.data.vertices));mw=o.matrix_world;me=o.data
    V=np.array([mw@v.co for v in me.vertices]);N=np.array([mw.to_3x3()@v.normal for v in me.vertices]);b=arm.data.bones;names=[q.name for q in b];ix={n:i for i,n in enumerate(names)};K=np.zeros((len(V),len(names)),np.float32)
    for v in me.vertices:
        for g in v.groups:
            n=o.vertex_groups[g.group].name
            if n in ix: K[v.index,ix[n]]=g.weight
    np.savez_compressed(W+f'/rig/{h}.npz',v=V,n=N,w=K,names=names,head=np.array([arm.matrix_world@q.head_local for q in b]),tail=np.array([arm.matrix_world@q.tail_local for q in b]),f=np.array([list(t.vertices) for t in (me.calc_loop_triangles() or me.loop_triangles)]))
    J={n:np.round(np.array(arm.matrix_world@b[n].head_local),3) for n in('pelvis','spine_03','neck_01','Head','upperarm_l','lowerarm_l','hand_l','middle_03_l','thigh_l','calf_l','foot_l','ball_l')}
    print('HERO',h,'top',V[:,2].max().round(3),'low',V[:,2].min().round(3),'tipx',V[:,0].max().round(3),'tipz',V[np.argmax(V[:,0]),2].round(3),{k:v.tolist() for k,v in J.items()})
