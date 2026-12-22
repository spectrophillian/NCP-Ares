"""PS2-era texture budgets: caps every 3D texture's import size (Godot's process/size_limit).
UI art is left alone. Run after adding textures, then `godot --headless --path . --import`.
	python3 tools/ps2_textures.py"""
import glob, os, re
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
rules = [   # (glob, limit) - first match wins
	("assets/chars/mh/tex/*_eye.png.import", 128),
	("assets/chars/mh/tex/eyebrow*.import", 128),
	("assets/chars/mh/tex/eyelash*.import", 128),
	("assets/chars/mh/tex/*.import", 256),
	("assets/textures/fabric/*.import", 128),
	("assets/textures/*/*.import", 256),
	("assets/chars/*.import", 256),
]
done = set()
for pat, lim in rules:
	for p in glob.glob(os.path.join(root, pat)):
		if p in done or not re.search(r"\.(png|jpg|jpeg|webp)\.import$", p): continue
		done.add(p)
		s = open(p).read()
		if "process/size_limit=" in s: s = re.sub(r"process/size_limit=\d+", "process/size_limit=%d" % lim, s)
		else: s = s.replace("[params]\n", "[params]\n\nprocess/size_limit=%d\n" % lim)
		open(p, "w").write(s)
print("capped", len(done), "textures")
