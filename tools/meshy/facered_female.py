import bpy,numpy as np
S='/tmp/claude-1000/s/880693755564/scratchpad/'
bpy.ops.wm.open_mainfile(filepath=S+'fem_full.blend');o=bpy.data.objects['body'];me=o.data;bpy.context.view_layer.objects.active=o;o.select_set(True)
def region():
    n=len(me.vertices);V=np.empty(n*3);me.vertices.foreach_get('co',V);x,y,z=V.reshape(-1,3).T
    f=(z>1.55)&(z<1.79)&(y<.115)&(np.abs(x-.055)<.09)
    L=np.empty(len(me.loops),int);me.loops.foreach_get('vertex_index',L);return f,int(f[L.reshape(-1,3)].all(1).sum()),len(me.polygons)
def dec(prot,target,fac):
    g=o.vertex_groups.new(name='k');g.add([int(i) for i in np.nonzero(prot)[0]],1.0,'REPLACE')
    m=o.modifiers.new('d','DECIMATE');m.ratio=target/len(me.polygons);m.vertex_group='k';m.invert_vertex_group=True;m.vertex_group_factor=fac;m.use_collapse_triangulate=True
    bpy.ops.object.modifier_apply(modifier='d');o.vertex_groups.clear()
f,ft,t=region();dec(f,190000+ft,1e-6);f,ft,t=region();print('mid',ft,t);dec(~f,t-ft+13000,0);f,ft,t=region();print('face',ft,t)
bpy.ops.wm.save_as_mainfile(filepath=S+'fem_mid3.blend')
