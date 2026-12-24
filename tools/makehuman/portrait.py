"""Player and disciple head in millimetres relative to the MakeHuman nose. UVs carry
face-plane coordinates to the ink shader, independent of the animation."""
import math
from hanfu import Piece, smooth, blend


def head(b, h, female):
	# Keep the neck and ears. The new jaw overlaps the neck even when looking up.
	cut = []
	for i, (x, y, z) in enumerate(b.co):
		d = y - h.nose.y
		if z < h.nose.z - 0.095 or not b.visible[i]: continue
		if abs(x) > 0.069 and 0.082 < d < 0.143 and -0.02 < z-h.nose.z < 0.053: continue
		if z > h.nose.z - 0.025 or d < 0.07: cut.append(i)
	b.obj.vertex_groups["body"].remove(cut)
	# height, half-width, front, rear, nose relief
	profile = [
		(-78, 0.1, 27, 27.1, 0), (-75, 15, 20, 46, 0), (-64, 34, 17, 81, 0),
		(-48, 51, 15, 125, 0), (-33, 61, 13, 157, 0), (-23, 65, 12, 176, 0),
		(-12, 69, 13, 188, 0), (-7, 71, 13, 193, 5), (0, 73, 14, 198, 16),
		(9, 75, 14, 203, 12), (23, 77, 14, 209, 6), (38, 78, 13, 212, 2),
		(52, 78, 12, 214, 0), (76, 77, 12, 211, 0), (98, 71, 18, 202, 0),
		(120, 61, 32, 185, 0), (139, 43, 58, 158, 0), (149, 1, 106, 108, 0)]
	pc = Piece("portrait", "g_face")
	P = []; UV = []
	scale = 0.94 if female else 1
	for z, width, front, back, relief in profile:
		row = []; uv = []
		for i in range(-32,33):
			a = math.pi*i/32
			x = math.sin(a)*width
			# Flatten the cheek plane and sharpen the bridge in profile.
			depth = 0.5*(1-math.cos(a))
			d = front + (back-front)*depth**1.18
			if abs(i)<3: d -= relief*(1-abs(i)/3)**2
			jaw = 1 - (0.09 if female else 0)*smooth(0,-60,z)
			row.append((x*scale*jaw/1000, h.nose.y+d*scale/1000, h.nose.z+z*scale/1000))
			u = x if abs(i)<=16 else math.copysign(width+3*(abs(i)-16),i)
			uv.append((0.5+u/320, 0.5+z/320))
		P.append(row); UV.append(uv)
	pc.grid(P, UV)
	pc.w = [{"Head":1.0}]*len(pc.v)
	# Bridge the trimmed throat to the underside of the jaw. This sits inside
	# the neck and only shows where the original chin was removed.
	angles = [math.tau*i/20 for i in range(20)]
	rings = [(-0.118,0.017,0.15),(-0.081,0.029,0.14),(-0.052,0.035,0.125),(-0.012,0.035,0.113)]
	P = []; UV = []
	for dz, r, depth in rings:
		P.append([(r*math.sin(a)*scale, h.nose.y+(depth-r*math.cos(a))*scale,
		           h.nose.z+dz*scale) for a in angles])
		UV.append([(0.12,0.14)]*len(angles))
	start = pc.grid(P, UV, wrap=True)
	for i in range(start,len(pc.v)):
		t = smooth(-0.115,-0.032,pc.v[i].z-h.nose.z)
		pc.w[i] = blend({"neck_01":1.0},{"Head":1.0},t)
	return pc
