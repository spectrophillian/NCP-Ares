# blender -b --factory-startup -P sample_fbx.py -- <folder with the Meshy .fbx> <out.json>  (UE5 Mannequin template, 60 fps)
import bpy,sys,json,glob
f=glob.glob(sys.argv[-2]+'/**/*.fbx',recursive=True)[0];bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.fbx(filepath=f)
sc=bpy.context.scene;o=[x for x in bpy.data.objects if x.type=='ARMATURE'][0];a0,a1=map(int,bpy.data.actions[0].frame_range)
# to the game's axes: x left, y up, z ahead (blender: character faces -Y)
from mathutils import Matrix
C=Matrix(((1,0,0),(0,0,1),(0,-1,0)));out=dict(fps=sc.render.fps/sc.render.fps_base,names=[b.name for b in o.data.bones],rest={},P=[],R=[])
def rp(m): r=C@m.to_3x3().normalized();p=C@m.to_translation();return [list(p),[list(x) for x in r]]
for b in o.data.bones: out['rest'][b.name]=rp(o.matrix_world@b.matrix_local)
for f in range(a0,a1+1):
    sc.frame_set(f);q=[rp(o.matrix_world@o.pose.bones[n].matrix) for n in out['names']];out['P'].append([x[0] for x in q]);out['R'].append([x[1] for x in q])
json.dump(out,open(sys.argv[-1],'w'));n=out['names']
for b in('pelvis','foot_l','foot_r','ball_l','hand_l','head'):
    print('SAMP',b,[[round(v,2) for v in out['P'][i][n.index(b)]] for i in(0,len(out['P'])//4,len(out['P'])//2,-1)])
