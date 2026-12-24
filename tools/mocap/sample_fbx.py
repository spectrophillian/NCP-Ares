# Every animation in a Meshy .fbx (UE5 Mannequin template, 60 fps) -> <out>/<Clip>.npz, for the Meshy class in clips.py
#   blender -b --factory-startup -P sample_fbx.py -- <file.fbx> <out folder>
import bpy,sys,os,numpy as np
from mathutils import Matrix
f,out=sys.argv[-2:];os.makedirs(out,exist_ok=True);bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.fbx(filepath=f)
sc=bpy.context.scene;o=[x for x in bpy.data.objects if x.type=='ARMATURE'][0]
for m in [x for x in bpy.data.objects if x.type=='MESH']: bpy.data.objects.remove(m)
C=Matrix(((1,0,0),(0,0,1),(0,-1,0)))   # x = the body's left, y up, z ahead
N=['pelvis','spine_01','spine_02','spine_03','neck_01','head']+[b+s for s in('_l','_r') for b in('clavicle','upperarm','lowerarm','hand','thigh','calf','foot','ball')]
def rp(m): return np.array(C@m.to_translation()),np.array(C@m.to_3x3().normalized())
rest=[rp(o.matrix_world@o.data.bones[n].matrix_local) for n in N]
for a in bpy.data.actions:
    o.animation_data.action=a
    if hasattr(a,'slots') and a.slots: o.animation_data.action_slot=a.slots[0]
    P=[];R=[]
    for q in range(int(a.frame_range[0]),int(a.frame_range[1])+1):
        sc.frame_set(q);x=[rp(o.matrix_world@o.pose.bones[n].matrix) for n in N];P.append([v[0] for v in x]);R.append([v[1] for v in x])
    n=a.name.split('|')[1] if '|' in a.name else a.name
    np.savez_compressed(f'{out}/{n}.npz',fps=sc.render.fps/sc.render.fps_base,names=N,rp=np.float32([v[0] for v in rest]),rr=np.float32([v[1] for v in rest]),P=np.float32(P),R=np.float32(R));print('ACT',n,len(P))
