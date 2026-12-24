import bpy
S='/tmp/claude-1000/s/880693755564/scratchpad/'
bpy.ops.wm.open_mainfile(filepath=S+'mc_rig_f45.blend');o=bpy.data.objects['body'];arm=bpy.data.objects['Armature']
while o.data.color_attributes: o.data.color_attributes.remove(o.data.color_attributes[0])
m=o.data.materials[0];bc=None
for nd in m.node_tree.nodes:
    if nd.type=='BSDF_PRINCIPLED':
        for l in nd.inputs['Base Color'].links: bc=l.from_node.image
import glob
src=[p for p in glob.glob(S+'meshy/1/*/*texture.png')][0]
im=bpy.data.images.load(src);im.scale(2048,2048);im.filepath_raw=S+'rigout/tex/mc_cultivator_diffuse.png';im.file_format='PNG';im.save()
im2=bpy.data.images.load(S+'rigout/tex/mc_cultivator_diffuse.png')
n=bpy.data.materials.new('mc_cultivator.body');n.use_nodes=True;t=n.node_tree.nodes.new('ShaderNodeTexImage');t.image=im2
b=[q for q in n.node_tree.nodes if q.type=='BSDF_PRINCIPLED'][0];n.node_tree.links.new(t.outputs[0],b.inputs['Base Color']);b.inputs['Roughness'].default_value=1
o.data.materials.clear();o.data.materials.append(n)
for q in list(bpy.data.objects):
    if q not in(o,arm): bpy.data.objects.remove(q,do_unlink=True)
arm.name='mc_cultivator'
bpy.ops.export_scene.gltf(filepath=S+'rigout/mc_cultivator.gltf',export_format='GLTF_SEPARATE',export_texture_dir='tex',export_animations=False,export_skins=True,export_yup=True,export_tangents=True)
