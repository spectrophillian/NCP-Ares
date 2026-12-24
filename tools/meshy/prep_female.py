import bpy,numpy as np,glob
from mathutils import Vector
S='/tmp/claude-1000/s/880693755564/scratchpad/'
f=(glob.glob(S+'meshyf/**/*.fbx',recursive=True)+glob.glob(S+'meshyf/**/*.glb',recursive=True))[0]
bpy.ops.wm.read_factory_settings(use_empty=True)
(bpy.ops.import_scene.fbx if f.endswith('fbx') else bpy.ops.import_scene.gltf)(filepath=f)
for o in bpy.data.objects: print('OBJ',o.name,o.type,[round(x,3) for x in o.scale],len(o.data.bones) if o.type=='ARMATURE' else '')
ms=[o for o in bpy.data.objects if o.type=='MESH'];o=ms[0]
for q in bpy.data.objects: q.select_set(q in ms)
bpy.context.view_layer.objects.active=o
if len(ms)>1: bpy.ops.object.join()
o.name='body';o.parent=None;bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
me=o.data;me.calc_loop_triangles();n=len(me.vertices);V=np.empty(n*3);me.vertices.foreach_get('co',V);V=V.reshape(-1,3)
print('tris',len(me.loop_triangles),'min',V.min(0).round(3),'max',V.max(0).round(3),'images',[(i.name,tuple(i.size)) for i in bpy.data.images])
V[:,2]-=V[:,2].min();me.vertices.foreach_set('co',V.ravel());me.update()
bpy.ops.wm.save_as_mainfile(filepath=S+'fem_full.blend')
m=o.modifiers.new('d','DECIMATE');m.ratio=min(1,250000/len(me.loop_triangles));m.use_collapse_triangulate=True;bpy.ops.object.modifier_apply(modifier='d')
me.calc_loop_triangles();V=np.empty(len(me.vertices)*3);me.vertices.foreach_get('co',V);V=V.reshape(-1,3);T=np.empty(len(me.loop_triangles)*3,int);me.loop_triangles.foreach_get('vertices',T);np.savez(S+'fem.npz',V=V,T=T.reshape(-1,3))
bpy.ops.wm.save_as_mainfile(filepath=S+'fem_mid.blend')
sc=bpy.context.scene;cam=bpy.data.objects.new('c',bpy.data.cameras.new('c'));sc.collection.objects.link(cam);sc.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=1.0;cam.data.clip_end=20
sc.render.engine='BLENDER_WORKBENCH';sc.display.shading.color_type='TEXTURE';sc.display.shading.light='FLAT';sc.view_settings.view_transform='Standard';sc.view_settings.exposure=.6;sc.render.film_transparent=True
sc.render.resolution_x=sc.render.resolution_y=1000
for nm,d,c in(('F',(0,-1,0),(0,0,1.42)),('S',(1,0,0),(0,0,1.42)),('B',(0,1,0),(0,0,1.42)),('Fl',(0,-1,0),(0,0,.5)),('Sl',(1,0,0),(0,0,.5)),('Bl',(0,1,0),(0,0,.5))):
    d=Vector(d);cam.location=Vector(c)+d*5;cam.rotation_euler=d.to_track_quat('Z','Y').to_euler();sc.render.filepath=S+f'L_{nm}.png';bpy.ops.render.render(write_still=True)
