import bpy,numpy as np
S='/tmp/claude-1000/s/880693755564/scratchpad/'
bpy.ops.wm.open_mainfile(filepath=S+'mc_mid2.blend');o=bpy.data.objects['body'];me=o.data;bpy.context.view_layer.objects.active=o
def region():
    n=len(me.vertices);V=np.empty(n*3);me.vertices.foreach_get('co',V);x,y,z=V.reshape(-1,3).T
    f=(z>1.535)&(z<1.79)&(y<-.04)&(np.abs(x-.048)<.09)
    L=np.empty(len(me.loops),int);me.loops.foreach_get('vertex_index',L);return f,int(f[L.reshape(-1,3)].all(1).sum()),len(me.polygons)
f,ft,t=region();print('before',ft,t)
g=o.vertex_groups.new(name='k');g.add([int(i) for i in np.nonzero(~f)[0]],1.0,'REPLACE')
m=o.modifiers.new('d','DECIMATE');m.ratio=(t-ft+12000)/t;m.vertex_group='k';m.invert_vertex_group=True;m.vertex_group_factor=0;m.use_collapse_triangulate=True
bpy.ops.object.modifier_apply(modifier='d');o.vertex_groups.clear();f,ft,t=region();print('after',ft,t)
bpy.ops.wm.save_as_mainfile(filepath=S+'mc_mid3.blend')
