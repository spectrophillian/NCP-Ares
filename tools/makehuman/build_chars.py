"""Builds the cast with MakeHuman (MPFB) inside Blender and exports one glTF per character.

    blender -b --factory-startup=false -P tools/makehuman/build_chars.py -- [ids...]

Needs the MPFB extension and the MakeHuman CC0 system asset pack (see README).
Bodies, skins, eyes, brows, lashes and hair are CC0. Each export carries the
"game_engine" skeleton (Unreal-style names), which the game retargets onto the
animation library through assets/chars/bonemaps/ue_bonemap.tres.
"""
import bpy, os, sys
from mathutils import kdtree
from bl_ext.user_default.mpfb.services import HumanService, ObjectService
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hanfu

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "chars", "mh")

def pheno(gender, age, muscle=0.5, weight=0.5, height=0.5, cup=0.5, prop=0.6):
	return {"gender": gender, "age": age, "muscle": muscle, "weight": weight, "proportions": prop,
		"height": height, "cupsize": cup, "firmness": 0.5, "race": {"asian": 0.92, "caucasian": 0.08, "african": 0.0}}

# age: 0.5 = 25 years, 0.75 = ~50, 1.0 = 90
CAST = {
	# the player: idol-pretty (young, slim, idealised proportions; the face is shaped by FACE below)
	"hero_m":     (pheno(1.0, 0.43, 0.6, 0.4, 0.68, prop=0.95), "young_asian_male", "ponytail01", "eyebrow003", "brown"),
	"hero_f":     (pheno(0.0, 0.41, 0.48, 0.36, 0.6, 0.5, prop=0.95), "young_asian_female", "ponytail01", "eyebrow010", "brown"),
	"disciple_m": (pheno(1.0, 0.44, 0.55, 0.5, 0.5), "young_asian_male", "short02", "eyebrow003", "brown"),
	"disciple_m2": (pheno(1.0, 0.5, 0.6, 0.55, 0.58), "young_asian_male", "short04", "eyebrow007", "brownlight"),
	"disciple_f": (pheno(0.0, 0.44, 0.5, 0.45, 0.45, 0.4), "young_asian_female", "braid01", "eyebrow009", "brownlight"),
	"elder":      (pheno(1.0, 0.92, 0.35, 0.42, 0.55), "old_asian_male", "long01", "eyebrow002", "brown"),
	"archivist":  (pheno(1.0, 0.78, 0.35, 0.58, 0.45), "middleage_asian_male", "short04", "eyebrow004", "brown"),
	"alchemist":  (pheno(0.0, 0.72, 0.4, 0.55, 0.45, 0.5), "middleage_asian_female", "bob02", "eyebrow011", "brown"),
	"keeper":     (pheno(0.0, 0.52, 0.45, 0.48, 0.4, 0.5), "young_asian_female", "braid01", "eyebrow010", "brownlight"),
	"bandit":     (pheno(1.0, 0.62, 0.78, 0.66, 0.55), "middleage_asian_male", "short01", "eyebrow005", "brown"),
	"demon":      (pheno(1.0, 0.55, 0.5, 0.3, 0.6), "young_asian_male", "long01", "eyebrow006", "grey"),
	"boss":       (pheno(1.0, 0.86, 0.85, 0.55, 0.75), "old_asian_male", "long01", "eyebrow002", "brown"),
}

# face shaping (MakeHuman targets, 0..1): big clear eyes, a slim nose, a soft V-line jaw, closed full lips
_IDOL = [("head-oval", 0.55), ("head-fat-decr", 0.35), ("chin-width-decr", 0.55), ("chin-triangle", 0.25), ("chin-prominent-incr", 0.15),
	("chin-bones-decr", 0.3), ("l-cheek-volume-decr", 0.3), ("r-cheek-volume-decr", 0.3), ("l-cheek-bones-decr", 0.15), ("r-cheek-bones-decr", 0.15),
	("nose-scale-horiz-decr", 0.45), ("nose-point-width-decr", 0.5), ("nose-flaring-decr", 0.45), ("nose-nostrils-width-decr", 0.4), ("nose-point-up", 0.15),
	("nose-scale-vert-decr", 0.15), ("mouth-upperlip-height-decr", 0.25), ("mouth-lowerlip-height-decr", 0.2), ("mouth-cupidsbow-incr", 0.35),
	("mouth-angles-up", 0.2), ("neck-scale-horiz-decr", 0.2)]
FACE = {
	"hero_f": _IDOL + [("l-eye-scale-incr", 0.8), ("r-eye-scale-incr", 0.8), ("l-eye-height2-incr", 0.5), ("r-eye-height2-incr", 0.5),
		("l-eye-height1-incr", 0.3), ("r-eye-height1-incr", 0.3), ("l-eye-trans-in", 0.15), ("r-eye-trans-in", 0.15),
		("mouth-scale-horiz-decr", 0.3), ("mouth-scale-vert-decr", 0.3), ("mouth-lowerlip-middle-up", 0.4), ("forehead-scale-vert-decr", 0.2),
		("chin-height-decr", 0.3), ("nose-volume-decr", 0.4), ("head-scale-vert-decr", 0.1)],
	"hero_m": _IDOL + [("l-eye-scale-incr", 0.6), ("r-eye-scale-incr", 0.6), ("l-eye-height2-incr", 0.35), ("r-eye-height2-incr", 0.35),
		("l-eye-trans-in", 0.1), ("r-eye-trans-in", 0.1), ("mouth-scale-vert-decr", 0.35), ("mouth-lowerlip-middle-up", 0.4),
		("forehead-scale-vert-decr", 0.15), ("chin-height-decr", 0.45), ("nose-volume-decr", 0.45), ("nose-scale-vert-decr", 0.25), ("head-scale-vert-decr", 0.15)],
}

# outfits (see hanfu.py): robe = long wrap robe; ruqun = wrap top under a chest-high pleated skirt
OUTFIT = {
	# the player: one outfit per path (hero_<m|f>[_<path>]); the game picks it by the chosen path
	# no path yet: a travelling swordsman's mid-calf robe with arrow sleeves, wrist guards and trousers; a jacket over a mamian skirt
	"hero_m":      dict(kind="robe", hem=0.27, sleeves="narrow", bracers=True, ribbons=0.45, jade=True, pants=True, ease=0.03, flare=0.17),
	"hero_f":      dict(kind="aoqun", sleeves="mid", ribbons=0.6, jade=True, skirt_hem=0.04, skirt_flare=0.28),
	# Righteous: an immortal's floor-length robe, great sleeves, a sheer over-robe, long streamers
	"hero_m_righteous": dict(kind="robe", hem=0.05, sleeves="wide", vest=True, ribbons=0.85, jade=True, ease=0.026, trim_w=0.08),
	"hero_f_righteous": dict(kind="ruqun", hem=0.02, sleeves="wide", vest=True, pibo=True, ribbons=0.95, jade=True, trim_w=0.075),
	# Demonic: a close-cut riding robe with a torn hem, a high collar, a torn cape and wrist guards
	"hero_m_demonic":   dict(kind="robe", hem=0.17, jag=0.07, sleeves="narrow", bracers=True, collar="stand", cape=0.2, cape_jag=0.1,
	                         ribbons=0.75, pants=True, ease=0.016, flare=0.12, edge=0.04),
	"hero_f_demonic":   dict(kind="robe", hem=0.2, jag=0.06, sleeves="narrow", bracers=True, collar="stand", cape=0.26, cape_jag=0.09,
	                         ribbons=0.85, pants=True, ease=0.012, flare=0.1, sash_up=0.14, edge=0.04),
	# Beast: a sleeveless short robe under a pelt mantle, hide tassets on a belt, bound shins
	"hero_m_beast":     dict(kind="robe", hem_k=0.17, sleeves="none", bracers=True, fur=True, tassets=0.0, belt=True, pants=True, wraps=True,
	                         ribbons=0.0, ease=0.014, flare=0.08, jag=0.03),
	"hero_f_beast":     dict(kind="robe", hem_k=0.15, sleeves="none", bracers=True, fur=True, tassets=0.03, belt=True, pants=True, wraps=True,
	                         ribbons=0.0, ease=0.012, flare=0.08, jag=0.03, sash_up=0.13),
	"disciple_m":  dict(kind="robe", hem=0.32, sleeves="mid", ribbons=0.35, pants=True),
	"disciple_m2": dict(kind="robe", hem=0.32, sleeves="mid", ribbons=0.35, pants=True),
	"disciple_f":  dict(kind="ruqun", sleeves="mid", ribbons=0.5),
	"elder":       dict(kind="robe", hem=0.07, sleeves="wide", ribbons=0.6, jade=True, ease=0.03),
	"archivist":   dict(kind="robe", hem=0.08, sleeves="wide", ribbons=0.45, ease=0.028),
	"alchemist":   dict(kind="ruqun", sleeves="mid", ribbons=0.4),
	"keeper":      dict(kind="ruqun", sleeves="mid", ribbons=0.55, pibo=True),
	"bandit":      dict(kind="robe", hem=0.5, sleeves="narrow", ribbons=0.25, pants=True, flare=0.08),
	"demon":       dict(kind="robe", hem=0.06, sleeves="wide", ribbons=0.0, ease=0.026, jag=0.05, collar="stand"),
	"boss":        dict(kind="robe", hem=0.05, sleeves="wide", ribbons=0.7, jade=True, ease=0.032, cape=0.1, cape_jag=0.06),
}

# PS2 hair (hair.py): short = cap only (the game adds the topknot and crown); ponytail/braid/long hang on a cl_hair chain
HAIR = {
	# the heroes all wear a fringe and face-framing locks: curtain bangs for him, see-through bangs for her
	"hero_m":      dict(kind="ponytail", length=0.36, r=0.03, bangs="curtain", locks=0.0, bulk=0.018),
	"hero_f":      dict(kind="ponytail", length=0.6, r=0.036, bangs="straight", locks=0.08, bulk=0.018),
	"hero_m_righteous": dict(kind="long", length=0.48, width=0.2, bangs="curtain", locks=0.07),
	"hero_f_righteous": dict(kind="ponytail", length=0.7, r=0.036, bangs="straight", locks=0.16),
	"hero_m_demonic":   dict(kind="long", length=0.52, width=0.24, bangs="curtain", bang_len=1.3, locks=0.09),
	"hero_f_demonic":   dict(kind="long", length=0.6, width=0.22, bangs="straight", locks=0.16),
	"hero_m_beast":     dict(kind="braid", length=0.4, r=0.03, bangs="curtain", locks=0.05),
	"hero_f_beast":     dict(kind="braid", length=0.55, r=0.03, bangs="straight", locks=0.12),
	"disciple_m":  dict(kind="short"),
	"disciple_m2": dict(kind="short"),
	"disciple_f":  dict(kind="braid", length=0.48, r=0.026),
	"elder":       dict(kind="long", length=0.42, width=0.2, beard=0.2),
	"archivist":   dict(kind="short", beard=0.08),
	"alchemist":   dict(kind="bob"),
	"keeper":      dict(kind="braid", length=0.4, r=0.024),
	"bandit":      dict(kind="short"),
	"demon":       dict(kind="long", length=0.5, width=0.22),
	"boss":        dict(kind="long", length=0.38, width=0.24, beard=0.24),
}

def body_of(cid):
	"""Path outfits (hero_m_demonic...) reuse their character's body."""
	return cid if cid in CAST else next(k for k in CAST if cid.startswith(k + "_"))

ALL = list(CAST) + [k for k in OUTFIT if k not in CAST]

def build(cid):
	ph, skin, hair, brow, eyes = CAST[body_of(cid)]
	bpy.ops.wm.read_homefile(use_empty=True)
	info = HumanService._create_default_human_info_dict()
	# PS2 cast: MakeHuman's own low-poly proxy body (clean ~3k-triangle topology), no teeth, lashes or card hair
	proxy = "male1591/male1591.proxy" if ph["gender"] >= 0.5 else "female1605/female1605.proxy"
	info.update({"name": cid, "phenotype": ph, "rig": "game_engine", "proxy": proxy,
		"eyes": "low-poly/low-poly.mhclo", "eyebrows": "%s/%s.mhclo" % (brow, brow),
		"skin_mhmat": "%s/%s.mhmat" % (skin, skin), "skin_material_type": "GAMEENGINE",
		"eyes_material_type": "MAKESKIN", "eyes_material_settings": {}, "alternative_materials": {},
		"targets": [{"target": t, "value": v} for t, v in FACE.get(body_of(cid), [])]})
	settings = HumanService.get_default_deserialization_settings()
	settings.update({"subdiv_levels": 0})   # keep the joint helpers: the rig is fitted to them
	body = HumanService.deserialize_from_dict(info, settings)
	# eye colour: swap the MakeSkin eye texture
	eye_obj = ObjectService.find_object_of_type_amongst_nearest_relatives(body, "Eyes")
	if eye_obj and eye_obj.material_slots:
		for n in eye_obj.material_slots[0].material.node_tree.nodes:
			if n.type == "TEX_IMAGE" and n.image and "eye" in n.image.name.lower():
				p = os.path.join(os.path.dirname(n.image.filepath_raw), "%s_eye.png" % eyes)
				if os.path.exists(bpy.path.abspath(p)): n.image = bpy.data.images.load(p, check_existing=True)
	# the low-poly eyeballs sit deep in the sockets: bring them 2.5 mm forward (front is where the eyes are)
	if eye_obj:
		me = eye_obj.data
		ey = sum(v.co.y for v in me.vertices) / max(1, len(me.vertices))
		by = sum(v.co.y for v in body.data.vertices) / max(1, len(body.data.vertices))
		fwd = -0.0025 if ey < by else 0.0025
		if me.shape_keys:
			for kb in me.shape_keys.key_blocks:
				for d in kb.data: d.co.y += fwd
		for v in me.vertices: v.co.y += fwd
		print("eyes moved forward %.4f (eye y %.3f, body y %.3f)" % (fwd, ey, by))
	arm = ObjectService.find_object_of_type_amongst_nearest_relatives(body, "Skeleton")
	# match the animation library's names
	for old, new in (("head", "Head"), ("Root", "root")):
		if old in arm.data.bones: arm.data.bones[old].name = new
	# helper geometry is hidden by a Mask modifier; the exporter applies modifiers
	for o in bpy.data.objects:
		o.name = o.name.replace(cid + ".", "")
	base = bpy.data.objects["body"]
	prox = next(o for o in bpy.data.objects if o.type == "MESH" and o.name.startswith(("male1591", "female1605")))
	if cid in OUTFIT:
		hanfu.dress(base, arm, dict(OUTFIT[cid], hair=HAIR.get(cid)))   # tailored on the full-resolution base mesh
	body = to_proxy(base, prox)
	sheer = bpy.data.objects.get("garments_sheer")
	if sheer: sheer.hide_render = True
	bake_ao([body, bpy.data.objects["garments"]])
	if sheer:
		sheer.hide_render = False
		a = sheer.data.color_attributes.new("ao", "BYTE_COLOR", "POINT")
		for d in a.data: d.color = (1, 1, 1, 1)
		sheer.data.color_attributes.active_color = a
		sheer.data.color_attributes.render_color_index = sheer.data.color_attributes.active_color_index
	if PREVIEW: preview(cid)
	os.makedirs(OUT, exist_ok=True)
	path = os.path.abspath(os.path.join(OUT, cid + ".gltf"))
	# separate files with one shared texture folder: characters reuse the same skins, eyes and hair
	bpy.ops.export_scene.gltf(filepath=path, export_format="GLTF_SEPARATE", export_texture_dir="tex", export_tangents=True, export_apply=True, export_animations=False,
		export_morph=False, export_skins=True, export_yup=True, export_image_format="AUTO", export_vertex_color="ACTIVE")
	dg = bpy.context.evaluated_depsgraph_get()
	tris = 0; parts = []
	for o in bpy.data.objects:
		if o.type == "MESH":
			m = o.evaluated_get(dg).to_mesh(); m.calc_loop_triangles(); n = len(m.loop_triangles); tris += n; o.evaluated_get(dg).to_mesh_clear()
			parts.append("%s %d" % (o.name, n))
	print("PARTS", cid, ", ".join(parts))
	print("BUILT", cid, path, "tris", tris, "height %.2f" % max((o.matrix_world @ v.co).z for o in [body] for v in o.data.vertices))

PREVIEW = "--preview" in sys.argv

def to_proxy(base, prox):
	"""Swap the full-resolution base mesh for the low-poly proxy body. Skin the garments always cover was
	removed from the base mesh's "body" group by hanfu.dress: drop the proxy faces over it too."""
	import bmesh
	def rest_co(o):
		saved = [(m, m.show_viewport) for m in o.modifiers]
		for m, _ in saved: m.show_viewport = False
		dg = bpy.context.evaluated_depsgraph_get(); ev = o.evaluated_get(dg); me = ev.to_mesh()
		co = [o.matrix_world @ v.co for v in me.vertices]
		ev.to_mesh_clear()
		for m, sv in saved: m.show_viewport = sv
		return co
	bco = rest_co(base); pco = rest_co(prox)
	gi = base.vertex_groups["body"].index
	vis = [any(g.group == gi and g.weight > 0.5 for g in v.groups) for v in base.data.vertices]
	kd = kdtree.KDTree(len(bco))
	n = 0
	for i, c in enumerate(bco):
		# helper geometry (joints, clothes helpers) is outside "body" from the start: index only the skin
		if i < BASE_SKIN_VERTS: kd.insert(c, i); n += 1
	kd.balance()
	hidden = [not vis[kd.find(c)[1]] for c in pco]
	bpy.ops.object.select_all(action="DESELECT")
	prox.select_set(True); bpy.context.view_layer.objects.active = prox
	if prox.data.shape_keys: bpy.ops.object.shape_key_remove(all=True, apply_mix=True)
	bm = bmesh.new(); bm.from_mesh(prox.data)
	bm.faces.ensure_lookup_table()
	dead = [f for f in bm.faces if all(hidden[v.index] for v in f.verts)]
	bmesh.ops.delete(bm, geom=dead, context="FACES")
	bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
	bm.to_mesh(prox.data); bm.free()
	bpy.data.objects.remove(base, do_unlink=True)
	prox.name = "body"
	return prox

BASE_SKIN_VERTS = 13380   # the MakeHuman base mesh's skin; helpers follow

def bake_ao(objs):
	"""PS2-style pre-lighting: ambient occlusion baked into a vertex colour layer (COLOR_0), which the game
	multiplies in. Done in the A-pose rest, so it darkens folds, collars, under the hair and inside sleeves."""
	sc = bpy.context.scene
	sc.render.engine = "CYCLES"; sc.cycles.samples = 96
	try:
		prefs = bpy.context.preferences.addons["cycles"].preferences
		prefs.compute_device_type = "OPTIX"; prefs.get_devices(); sc.cycles.device = "GPU"
	except Exception: pass
	if sc.world is None:
		sc.world = bpy.data.worlds.new("ao")
	sc.world.light_settings.distance = 0.1
	bpy.ops.object.select_all(action="DESELECT")
	for o in objs:
		for a in list(o.data.color_attributes): o.data.color_attributes.remove(a)
		a = o.data.color_attributes.new("ao", "BYTE_COLOR", "POINT")
		o.data.color_attributes.active_color = a
		o.data.color_attributes.render_color_index = o.data.color_attributes.active_color_index
		o.select_set(True)
	bpy.context.view_layer.objects.active = objs[0]
	bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")

def preview(cid):
	"""Quick Cycles render of the dressed character (front and three-quarter) into shots/blend_<id>_*.png."""
	from mathutils import Vector
	sc = bpy.context.scene
	sc.render.engine = "CYCLES"; sc.cycles.samples = 24; sc.cycles.use_denoising = True
	try:
		bpy.context.preferences.addons["cycles"].preferences.compute_device_type = "OPTIX"
		bpy.context.preferences.addons["cycles"].preferences.get_devices(); sc.cycles.device = "GPU"
	except Exception: pass
	sc.render.resolution_x = 900; sc.render.resolution_y = 1200
	world = bpy.data.worlds.new("w"); world.use_nodes = True; sc.world = world
	world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.6, 0.62, 1); world.node_tree.nodes["Background"].inputs[1].default_value = 0.6
	sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN")); sc.collection.objects.link(sun)
	sun.data.energy = 3.0; sun.rotation_euler = (0.9, 0.2, 0.6)
	cols = {"g_outer": (0.18, 0.36, 0.33), "g_trim": (0.05, 0.12, 0.13), "g_inner": (0.85, 0.84, 0.8), "g_sash": (0.06, 0.15, 0.16),
	        "g_skirt": (0.7, 0.72, 0.7), "g_gauze": (0.8, 0.85, 0.9), "g_boots": (0.05, 0.04, 0.04), "g_pants": (0.25, 0.25, 0.27), "g_jade": (0.3, 0.6, 0.45), "g_hair": (0.03, 0.025, 0.02), "g_beard": (0.03, 0.025, 0.02)}
	for m in bpy.data.materials:
		if m.name in cols:
			m.use_nodes = True
			bsdf = m.node_tree.nodes.get("Principled BSDF")
			if bsdf: bsdf.inputs["Base Color"].default_value = cols[m.name] + (1,); bsdf.inputs["Roughness"].default_value = 0.7
	cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
	cam.data.lens = 50
	out = os.path.abspath(os.path.join(OUT, "..", "..", "..", "shots"))
	for tag, ang in (("front", 0.0), ("tq", 0.7), ("side", 1.57), ("back", 3.14)):
		d = 4.2
		cam.location = (math.sin(ang) * d, -math.cos(ang) * d, 1.0)
		cam.rotation_euler = (math.radians(90), 0, ang)
		sc.render.filepath = os.path.join(out, "blend_%s_%s.png" % (cid, tag))
		bpy.ops.render.render(write_still=True)

import math

if __name__ == "__main__":
	ids = [a for a in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) if not a.startswith("--")]
	for cid in ids or ALL:
		build(cid)
