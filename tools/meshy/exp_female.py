import bpy
S='/tmp/claude-1000/s/880693755564/scratchpad/'
bpy.ops.wm.open_mainfile(filepath=S+'mcf_rig.blend');o=bpy.data.objects['body'];arm=bpy.data.objects['Armature']
while o.data.color_attributes: o.data.color_attributes.remove(o.data.color_attributes[0])
m=o.data.materials[0];bc=None
for nd in m.node_tree.nodes:
    if nd.type=='BSDF_PRINCIPLED':
        for l in nd.inputs['Base Color'].links: bc=l.from_node.image
import glob
src=[p for p in glob.glob(S+'meshyf/*/*texture.png')][0]
im=bpy.data.images.load(src);im.scale(2048,2048);im.filepath_raw=S+'rigoutf/tex/mc_cultivator_f_diffuse.png';im.file_format='PNG';im.save()
im2=bpy.data.images.load(S+'rigoutf/tex/mc_cultivator_f_diffuse.png')
n=bpy.data.materials.new('mc_cultivator_f.body');n.use_nodes=True;t=n.node_tree.nodes.new('ShaderNodeTexImage');t.image=im2
b=[q for q in n.node_tree.nodes if q.type=='BSDF_PRINCIPLED'][0];n.node_tree.links.new(t.outputs[0],b.inputs['Base Color']);b.inputs['Roughness'].default_value=1
o.data.materials.clear();o.data.materials.append(n)
for q in list(bpy.data.objects):
    if q not in(o,arm): bpy.data.objects.remove(q,do_unlink=True)
arm.name='mc_cultivator_f'
from mathutils import Matrix
K=Matrix.Scale(.96,4);mo=o.modifiers[0];mo.object=None;o.parent=None;o.data.transform(K);arm.data.transform(K);o.matrix_world=Matrix();arm.matrix_world=Matrix();o.parent=arm;mo.object=arm
bpy.ops.export_scene.gltf(filepath=S+'rigoutf/mc_cultivator_f.gltf',export_format='GLTF_SEPARATE',export_texture_dir='tex',export_animations=False,export_skins=True,export_yup=True,export_tangents=True)
