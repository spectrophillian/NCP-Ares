import bpy,numpy as np,glob
S='/tmp/claude-1000/s/880693755564/scratchpad/'
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.fbx(filepath=glob.glob(S+'meshy/1/*/*.fbx')[0])
o=[o for o in bpy.data.objects if o.type=='MESH'][0];o.name='body';bpy.context.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
me=o.data;n=len(me.vertices);V=np.empty(n*3);me.vertices.foreach_get('co',V);V=V.reshape(-1,3);V[:,2]-=V[:,2].min();me.vertices.foreach_set('co',V.ravel());me.update()
L=np.empty(len(me.loops),int);me.loops.foreach_get('vertex_index',L);T=L.reshape(-1,3);uv=np.empty(len(L)*2);me.uv_layers[0].data.foreach_get('uv',uv);uv=uv.reshape(-1,3,2)
c=V[T].mean(1);k=(c[:,2]>1.52)&(c[:,2]<1.80)&(np.abs(c[:,0]-.048)<.12)
np.savez(S+'head.npz',P=V[T[k]],UV=uv[k])
x,y,z=V.T;f=(z>1.54)&(z<1.785)&(y<-.045)&(np.abs(x-.048)<.085);print('face verts full',int(f.sum()))
g=o.vertex_groups.new(name='k');g.add([int(i) for i in np.nonzero(f)[0]],1.0,'REPLACE')
m=o.modifiers.new('d','DECIMATE');m.ratio=(190000+2*f.sum())/len(T);m.vertex_group='k';m.invert_vertex_group=True;m.vertex_group_factor=1e-6;m.use_collapse_triangulate=True
bpy.ops.object.modifier_apply(modifier='d');o.vertex_groups.clear();print('mid2',len(me.polygons));bpy.ops.wm.save_as_mainfile(filepath=S+'mc_mid2.blend')
