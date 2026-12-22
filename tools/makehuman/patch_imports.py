"""Adds the retarget settings to every assets/chars/mh/*.gltf.import (run after Godot first imports them)."""
import glob, os, re
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "chars", "mh")
for p in glob.glob(os.path.join(root, "*.gltf.import")):
	cid = os.path.basename(p)[:-len(".gltf.import")]
	s = open(p).read()
	sub = '''_subresources={
"nodes": {
"PATH:%s/Skeleton3D": {
"retarget/bone_map": Resource("res://assets/chars/bonemaps/ue_bonemap.tres"),
"retarget/bone_renamer/rename_bones": true,
"retarget/bone_renamer/unique_node/skeleton_name": "GeneralSkeleton",
"retarget/remove_tracks/unmapped_bones": true,
"retarget/rest_fixer/fix_silhouette/enable": true,
"retarget/rest_fixer/overwrite_axis": true
}
}
}''' % cid
	s = re.sub(r"_subresources=\{.*?\n\}(\n\}\n\})?", lambda m: sub, s, count=1, flags=re.S) if "_subresources={}" not in s else s.replace("_subresources={}", sub)
	s = s.replace("meshes/generate_lods=true", "meshes/generate_lods=true")
	open(p, "w").write(s)
	print("patched", cid)
