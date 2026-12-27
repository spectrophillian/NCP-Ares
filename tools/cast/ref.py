# blender -b -P ref.py -- <file.blend|gltf> <out prefix>      front / side / back pictures of a model at rest, even light, white ground
import bpy,sys,math
from mathutils import Vector
F,OUT=sys.argv[-2:]
if F.endswith('.blend'): bpy.ops.wm.open_mainfile(filepath=F)
else:
    bpy.ops.wm.read_factory_settings(use_empty=True);(bpy.ops.import_scene.gltf)(filepath=F)
sc=bpy.context.scene
for o in list(bpy.data.objects):
    if o.type in('LIGHT','CAMERA'): bpy.data.objects.remove(o)
    elif o.type=='ARMATURE': o.data.pose_position='REST';o.hide_render=True
ms=[o for o in bpy.data.objects if o.type=='MESH' and len(o.data.vertices)>500]
for o in bpy.data.objects:
    if o.type=='MESH' and o not in ms: o.hide_render=True
for m in bpy.data.materials:
    if not m.use_nodes: continue
    for n in m.node_tree.nodes:
        if n.type=='BSDF_PRINCIPLED': n.inputs['Roughness'].default_value=.75;n.inputs['Specular IOR Level'].default_value=.25
pts=[o.matrix_world@Vector(c) for o in ms for c in o.bound_box];lo=min(p.z for p in pts);hi=max(p.z for p in pts);print('height',hi-lo)
w=bpy.data.worlds.new('w');sc.world=w;w.use_nodes=True;bg=[n for n in w.node_tree.nodes if n.type=='BACKGROUND'][0];bg.inputs[0].default_value=(1,1,1,1);bg.inputs[1].default_value=.75
for r,e in(((-.9,0,.5),1.6),((-.9,0,-.7),.7)):
    l=bpy.data.objects.new('s',bpy.data.lights.new('s','SUN'));l.rotation_euler=(math.pi/2+r[0],0,r[2]);l.data.energy=e;l.data.angle=.6;sc.collection.objects.link(l)
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c'));sc.collection.objects.link(cam);sc.camera=cam;cam.data.lens=85
sc.render.engine='BLENDER_EEVEE' if 'BLENDER_EEVEE' in [i.identifier for i in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE_NEXT'
sc.view_settings.view_transform='Standard';sc.render.film_transparent=True;sc.render.resolution_x=1024;sc.render.resolution_y=1536
h=hi-lo;mid=Vector((0,0,lo+h*.5));dist=h*1.12*85/36*1536/1536
for nm,a in(('f',0),('q',35),('b',180)):
    d=Vector((math.sin(math.radians(a)),-math.cos(math.radians(a)),0));cam.location=mid+d*dist;cam.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler();sc.render.filepath=f'{OUT}_{nm}.png';bpy.ops.render.render(write_still=True)
