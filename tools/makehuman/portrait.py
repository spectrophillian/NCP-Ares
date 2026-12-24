"""Low-poly head sculpt for the travellers and disciples.

Work from the fitted eyes so the same proportions apply across the cast.
Coordinates here are millimetres relative to the midpoint of the two eyes.
"""
import bpy
from math import exp
from mathutils import Vector
from hanfu import smooth


def sculpt(body, eyes, female):
	parts = [o for o in bpy.data.objects if o.type == "MESH" and
	         (o in (body, eyes) or o.name.startswith(("eyebrow", "eyelash")))]
	for obj in parts:
		if obj.data.shape_keys:
			bpy.context.view_layer.objects.active = obj
			bpy.ops.object.shape_key_remove(all=True, apply_mix=True)
	center = sum((Vector(v) for v in eyes.bound_box), Vector()) / 8

	# Apply the same tilt to the eyelids, lashes and eyeballs. The orbital
	# opening narrows slightly toward the outer corners.
	for obj in parts:
		for v in obj.data.vertices:
			x, d, z = (v.co-center)*1000
			u = abs(x)
			if z < -132 or z > 65 or d > 69 or u > 80: continue
			front = smooth(69, 20, d)
			nose = exp(-((z+37)/22)**2)*smooth(35, 14, u)
			mouth = exp(-((z+67)/16)**2)*smooth(38, 17, u)
			chin = smooth(-65,-100,z)*smooth(-130,-109,z)
			jaw = smooth(-14,-90,z)*smooth(-135,-108,z)*smooth(18,45,u)
			socket = smooth(28,6,abs(z))*smooth(6,19,u)*smooth(64,46,u)
			dx = -x*(0.19*nose + 0.025*mouth + (0.155 if female else 0.095)*jaw)
			dz = (u-31)*0.08*socket
			dz -= (0.11 if female else 0.105)*z*socket
			if obj.name.startswith("eyebrow"):
				dz += (z-13)*0.30 + 1.3
			dz += 6.5*chin - (z+67)*0.30*mouth + 1.3*mouth
			# Narrow bridge, shallow philtrum, defined chin in profile.
			dd = -2.7*exp(-(x/9)**2-((z+23)/22)**2) + 2.3*mouth - 2.4*chin
			v.co += Vector((dx, dd, dz))*front/1000
		obj.data.update()
	bpy.context.view_layer.objects.active = body
	return center


def paint(body, center):
	"""Broad painted shadow shapes survive the mesh reduction and distant mips."""
	colors = body.data.color_attributes["ao"].data
	for v in body.data.vertices:
		x, d, z = (v.co-center)*1000
		u = abs(x)
		front = smooth(43, 9, d)
		socket = exp(-((u-31)/22)**2-((z-2)/11)**2)
		lip = exp(-((z+67)/6.5)**2)*smooth(25,11,u)
		hairline = smooth(28,62,z)
		shadow = front*(0.48*socket+0.16*hairline)
		red = front*(0.07*lip + 0.07*socket)
		colors[v.index].color = (1-shadow,1-shadow-red,1-shadow-red*0.86,1)
