"""Generate Nine Cloud Peak's courtyard. Blender -b --factory-startup -P tools/blender/courtyard.py"""
from math import cos, sin, tau, pi
from pathlib import Path
import random
import sys

import bpy
import bmesh
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets/models/courtyard'
SOURCE = ROOT / 'art_source/courtyard/courtyard.blend'
PALETTE = dict(timber='392b23', lacquer='582921', tile='23282a', trim='324846',
               gold='907345', stone='767065', rock='535852', plaster='aa9978',
               silk='60322b', paper='c85435', wick='f1ce8e', iron='302c28', bronze='5d5039',
               steel='818886', ash='847764', lattice='726146', bark='514334', cushion='684630')
SIDES = (-1, 1)
verts, faces, slots = [], [], []
parts = []


def skin(rings, mat):
    """Close a stack of corresponding polygon loops. Each shell stays selectable with L."""
    start, n = len(verts), len(rings[0])
    verts.extend(v for ring in rings for v in ring)
    faces.append(list(reversed(range(start, start + n))))
    for _ in rings[1:]:
        for j in range(n):
            a, b = start + j, start + (j + 1) % n
            faces.append([a, b, b+n, a+n])
        start += n
    faces.append(list(range(start, start+n)))
    slots.extend([mat] * (2 + (len(rings)-1)*n))


def beam(a, b, width, mat, depth=None, taper=1):
    a, b = Vector(a), Vector(b)
    axis = (b-a).normalized()
    u = axis.cross(Vector((0, 0, 1)))
    if u.length < .001:
        u = Vector((1, 0, 0))
    u.normalize()
    v = axis.cross(u)
    corners = [u*x*width/2 + v*y*(depth or width)/2 for x, y in ((1,1),(-1,1),(-1,-1),(1,-1))]
    skin([[p + d*s for d in corners] for p, s in ((a, 1), (b, taper))], mat)


def box(x, y, z, w, d, h, mat):
    beam((x,y,z-h/2), (x,y,z+h/2), w, mat, d)


def turn(x, y, profile, mat, n=10):
    skin([[(x+r*cos(tau*i/n), y+r*sin(tau*i/n), z) for i in range(n)]
          for z, r in profile], mat)


def finish(name, x, y):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    assert not mesh.validate(), name
    names = list(dict.fromkeys(slots))
    for k in names:
        mesh.materials.append(bpy.data.materials[k])
    for f, k in zip(mesh.polygons, slots):
        f.material_index = names.index(k)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    parts.append((obj, (x, y, 0)))
    print(name, sum(len(f.vertices)-2 for f in mesh.polygons), 'triangles')
    verts.clear()
    faces.clear()
    slots.clear()


def roof(w, d, z, rise):
    # Hipped roof with swept corners. Cross sections interpolate between ridge and drip edge.
    a, b = w/2, d/2
    ridge = a - b*.78
    def tile(u, t, s):
        return (u*(ridge+(a-ridge)*t), s*b*t,
                z + rise*((1-t)**1.85 + (.06+.36*t)*abs(u)**5))
    def strip(row1, row2):
        skin([[p, q, (q[0],q[1],q[2]-.14), (p[0],p[1],p[2]-.14)]
              for p,q in zip(row1,row2)], 'tile')
    for s in SIDES:
        last = None
        for i in range(-8,9):
            row = [tile(i/8,j/5,s) for j in range(6)]
            if last:
                strip(last, row)
                beam(last[-1],row[-1],.14,'tile')
            last = row
            if abs(i) == 8:
                for p,q in zip(row,row[1:]):
                    beam(p,q,.17,'tile')
                p = row[-1]
                q = (p[0]+i*.032,p[1]+s*.14,p[2]+.32)
                beam(p,q,.17,'tile',taper=.12)
            else:
                x,y,h = row[-1]
                beam((x,y-s*.14,h-.06),(x,y+s*.09,h-.06),.095,'tile')
        # Side slopes meet the hips and a matching centre seam.
        def flank(u, t):
            return (s*(ridge+(a-ridge)*t), u*t*b,
                    z+rise*((1-t)**1.85+.06*(1-t)+.42*t*abs(u)**4))
        for j in range(5):
            t, t1 = j/5, (j+1)/5
            edge = [flank(i/5,t1) for i in range(-5,6)]
            if j:
                strip([flank(i/5,t) for i in range(-5,6)],edge)
            else:
                for p,q in zip(edge,edge[1:]):
                    r = flank(0,0)
                    skin([[(*v[:2],v[2]+h) for v in (r,p,q)] for h in (0,-.14)],'tile')
        for p,q in zip(edge,edge[1:]):
            beam(p,q,.12,'tile')
        p = tile(s,0,1)
        q = (p[0]+.24*s,0,p[2]+.32)
        beam(p,q,.18,'tile')
        beam(q,(q[0]-.05*s,0,q[2]+.22),.12,'tile',taper=.4)
    for i in range(-5,5):
        beam(tile(i/5,0,1),tile((i+1)/5,0,1),.21,'tile')


def post(x, y, h):
    box(x,y,.13,.68,.68,.26,'rock')
    turn(x,y,[(.24,.32),(.39,.25),(.48,.31),(.54,.25)],'stone',8)
    turn(x,y,[(.5,.205),(h,.18)],'lacquer',10)
    for level in (.60,h-.83,h-.68):
        turn(x,y,[(level,.214),(level+.062,.214)],'gold',10)
    for i in range(3):
        box(x,y,h-.52+.17*i,.55+i*.38,.59+i*.27,.17,'trim' if i!=1 else 'timber')
    for s in SIDES:
        beam((x,y,h-1.1),(x+s*.91,y,h-.3),.15,'lacquer')


def lintel(y,z):
    # Recessed, weathered crossbeam with iron straps.
    box(0,y,z,2.38,.22,.59,'timber')
    for s in SIDES:
        box(0,y-.11,z+s*.24,2.46,.08,.048,'trim')
        box(s*1.04,y-.13,z,.096,.065,.6,'iron')
        for h in (-.16,.16):
            box(s*1.04,y-.172,z+h,.046,.023,.046,'bronze')


def buildings():
    for s in SIDES:
        post(s*2.35,0,4.35)
        box(0,0,3.55+s*.29,6.45,.42,.18,'lacquer')
        box(s*2.35,-.6,4.26,.15,1.17,.16,'timber')
    box(0,0,3.55,4.7,.31,.52,'trim')
    # A raised ridge beam and paired rafters tie the canopy to the post brackets.
    box(0,0,4.35,5.72,.44,.28,'timber')
    for x in (-2.35,0,2.35):
        box(x,0,4.84,.23,.26,.88,'lacquer')
        for s in SIDES:
            beam((x,0,4.96),(x,s*1.38,4.29),.17,'timber')
    lintel(-.36,3.61)
    roof(8.15,3.32,4.38,1.32)
    finish('gate',-9,3)

    for y in (-2.45,2.45):
        for x in (-4.2,-1.4,1.4,4.2):
            post(x,y,4.25)
        box(0,y,3.86,9.75,.39,.52,'timber')
        for h in (3.59,4.11):
            box(0,y,h,9.55,.44,.08,'trim')
    for s in SIDES:
        box(s*4.12,.41,1.96,.21,4.1,3.92,'plaster')
        for y in (-1.6,.38,2.4):
            box(s*4.21,y,2,.19,.19,4,'timber')
        for h in (.45,3.32):
            box(s*4.21,.4,h,.24,4.12,.2,'timber')
    box(0,2.36,2,8.22,.21,4,'plaster')
    box(0,-1.54,1.92,8.22,.17,3.84,'timber')
    for i in range(-3,3):
        x = i*1.34+.67
        box(x,-1.66,1.74,1.31,.1,3.28,'lacquer')
        box(x,-1.74,2.15,1.12,.07,1.98,'lattice')
        box(x,-1.74,.65,1.1,.07,.78,'timber')
        for j in range(5):
            box(x+(j-2)*.257,-1.79,2.15,.048,.055,2,'timber')
        for j in range(8):
            box(x,-1.8,1.19+.275*j,1.12,.06,.062,'timber')
        for h in (.28,1.06,3.18):
            box(x,-1.8,h,1.2,.08,.064,'timber')
    for s in SIDES:
        box(.17*s,-1.81,1.33,.12,.1,.33,'gold')
    for x in (-4.2,-1.4,1.4,4.2):
        box(x,-2.82,4.19,.16,1.04,.18,'timber')
    box(0,.35,4.19,8.48,4.08,.61,'timber')
    for x in (-4.2,-1.4,1.4,4.2):
        for s in SIDES:
            beam((x,s*1.32,4.77),(x,s*3.47,4.17),.22,'timber')
    # Clerestory rises through the lower eaves, with a continuous plaster band.
    box(0,-2.62,3.78,9.3,.16,.15,'trim')
    roof(12.32,8.35,4.28,1.68)
    box(0,0,5.75,8.56,4.72,2.44,'plaster')
    for s in SIDES:
        for t in SIDES:
            box(s*4.25,t*2.35,5.99,.18,.18,2.18,'timber')
        box(0,s*2.38,6.83,8.71,.19,.25,'timber')
        box(s*4.27,0,6.83,.19,4.8,.25,'timber')
    box(0,0,7.06,8.61,4.76,.39,'timber')
    roof(10.98,6.75,6.86,2.18)
    finish('hall',0,10)

    box(0,0,.35,4,.46,.7,'rock')
    box(0,0,1.51,4,.32,1.67,'plaster')
    for h in (.67,2.28):
        box(0,0,h,4,.44,.14,'stone')
    for s in SIDES:
        beam((0,0,2.63),(0,s*.48,2.32),4,'tile',.135)
    box(0,0,2.65,4,.145,.145,'tile')
    finish('wall',0,0)
    for z,w,h,m in ((1.24,.62,2.48,'rock'),(.16,.86,.32,'stone'),(2.45,.8,.2,'stone'),
                    (2.65,.91,.2,'tile'),(2.81,.61,.12,'tile')):
        box(0,0,z,w,w,h,m)
    finish('pier',3,0)
    box(0,0,.11,4,4,.22,'stone')
    finish('paving',6,0)
    for i in range(5):
        box(0,(i-2)*.38,.09*(i+1),4,.38,.18*(i+1),'stone')
    for s in SIDES:
        beam((s*1.89,-.95,.19),(s*1.89,.95,1.09),.23,'rock',.32)
    finish('steps',-4,0)
    for h,w,d,t,m in ((.41,11,7,.82,'rock'),(.823,11.3,7.3,.154,'stone')):
        box(0,0,h,w,d,t,m)
    finish('terrace',10,10)


def props():
    # Lantern hangs from its origin.
    turn(0,0,[(-.33,.019),(0,.019)],'iron',6)
    turn(0,0,[(-1,.16),(-.91,.28),(-.74,.34),(-.52,.34),(-.34,.22)],'paper',12)
    for z,r in ((-.34,.24),(-.52,.35),(-.74,.35),(-1,.19)):
        turn(0,0,[(z-.022,r),(z+.022,r)],'lacquer',12)
    for z,r in ((-.31,.19),(-1.06,.14)):
        turn(0,0,[(z-.039,r),(z+.039,r)],'gold',8)
    turn(0,0,[(-1.43,.07),(-1.13,.027),(-1.1,.05),(-1.04,.02)],'silk',6)
    finish('lantern',0,-2)

    # Cut stone lantern, matching the approach to the sect's main hall.
    turn(0,0,[(0,.39),(.12,.38),(.21,.26),(.25,.25)],'rock',8)
    turn(0,0,[(.24,.15),(1.2,.108),(1.27,.23)],'stone',8)
    box(0,0,1.3,.57,.57,.1,'rock')
    box(0,0,1.528,.36,.36,.37,'wick')
    for s in SIDES:
        for t in SIDES:
            box(s*.194,t*.194,1.53,.056,.056,.4,'stone')
    box(0,0,1.76,.66,.66,.09,'rock')
    skin([[(s*r,t*r,h) for s,t in ((1,1),(-1,1),(-1,-1),(1,-1))]
          for h,r in ((1.8,.34),(1.91,.145),(2,.068))], 'stone')
    turn(0,0,[(1.98,.058),(2.065,.086),(2.14,.015)],'rock',6)
    finish('path_light',-4,-3)

    turn(0,0,[(0,.36),(.19,.36),(.34,.21)],'rock',8)
    turn(0,0,[(.3,.052),(4.36,.036)],'timber',8)
    turn(0,0,[(4.22,.05),(4.38,.07),(4.56,.008)],'iron',6)
    box(0,0,4.08,.94,.068,.064,'timber')
    # Narrow, faded banner with a buckled hem and three fraying tails.
    for i in range(7):
        def seam(j):
            x = (j-3.5)*.101
            y = -.13+.043*sin(j*2.5)
            z = 1.24 + [.11,.24,.18,.35,.21,.23,.09,.16][j]
            return [(x,y,4.09),(x+.065,y-.045,z),(x+.065,y-.022,z),(x,y+.023,4.09)]
        skin([seam(i),seam(i+1)],'silk' if i in range(1,6) else 'timber')
    for i in (-1,0,1):
        beam((i*.21+.063,-.14,1.61),(i*.22+.09,-.18,.92+i*.12),.138,'silk',.021,taper=.3)
    finish('standard',2,-3)

    for i in range(3):
        x,y = cos(tau*i/3+.55),sin(tau*i/3+.55)
        beam((.57*x,.57*y,.02),(.34*x,.34*y,.55),.13,'bronze',taper=1.6)
    turn(0,0,[(.32,.26),(.49,.58),(.76,.7),(.94,.56),(1.05,.72),(1.12,.72),
              (1.12,.63),(.96,.54)],'bronze',12)
    turn(0,0,[(1.01,.57),(1.08,.61)],'ash',12)
    for z,r in ((.7,.69),(.78,.709),(1.06,.732)):
        turn(0,0,[(z,r),(z+.035,r)],'gold',12)
    for i in range(12):
        a = (i+.5)*tau/12
        turn(.66*cos(a),.66*sin(a),[(.58,.054),(.64,.054)],'gold',6)
    for s in SIDES:
        box(.74*s,0,1.16,.12,.24,.42,'bronze')
        box(.86*s,0,1.37,.35,.28,.105,'gold')
        box(1*s,0,1.18,.085,.25,.39,'bronze')
        box(.82*s,0,.98,.44,.27,.09,'bronze')
    for i in (-1,0,1):
        p = (.16*i,0,1.88-abs(i)*.12)
        beam((.11*i,0,1.05),p,.029,'lacquer')
        box(*p,.036,.036,.053,'paper')
    finish('censer',4.5,-4)

    turn(0,0,[(0,1.68),(.12,1.68),(.21,1.49),(.32,1.59)],'rock',12)
    turn(0,0,[(.32,1.6),(.39,1.6)],'stone',12)
    for i in range(8):
        for j in range(3):
            a,r = i*pi/4,1.03+j*.116
            for k in ([-1,1] if i&(1<<j) else [0]):
                length = .126 if k else .296
                def end(s):
                    d = k*.17+s*length
                    return (r*cos(a)-d*sin(a), r*sin(a)+d*cos(a), .397)
                beam(end(-1),end(1),.064,'gold',.014)
    turn(0,0,[(.39,.59),(.45,.71),(.56,.68),(.6,.55)],'cushion',16)
    turn(0,0,[(.48,.716),(.51,.716)],'silk',16)
    finish('meditation',8,-5)

    for s in SIDES:
        box(.75*s,0,.09,.26,.88,.18,'timber')
        box(.75*s,0,.88,.14,.16,1.63,'lacquer')
        box(.75*s,0,1.68,.17,.19,.12,'gold')
    for z in (.35,1.46):
        box(0,0,z,1.98,.12,.12,'timber')
    for i in range(3):
        z = .5+i*.411
        s = 1 if i != 1 else -1
        for x in (-.58,.58):
            box(x,-.04,z-.08,.41,.095,.095,'timber')
            box(x,-.16,z-.08,.079,.35,.09,'bronze')
        if i == 1:
            # Diamond-section naked blade, the outer swords stay in their scabbards.
            skin([[(x,-.22+u*r,z+v*r) for u,v in ((.034,0),(0,.08),(-.034,0),(0,-.08))]
                  for x,r in ((-.51,1),(.74,.82),(.97,.03))], 'steel')
        else:
            box(-.22,-.22,z,1.4,.11,.119,'trim' if i==0 else 'iron')
            for x in (-.89,-.59,.18,.41):
                box(x,-.22,z,.047,.129,.143,'gold')
        for side in SIDES:
            beam((.51*s,-.22,z),(.43*s,-.22,z+side*.163),.10,'gold',taper=.52)
        box(.76*s,-.22,z,.44,.085,.086,'silk')
        for j in range(5):
            box((.6+j*.072)*s,-.22,z,.018,.092,.094,'bronze')
        box(.99*s,-.22,z,.074,.129,.143,'gold')
        beam((1*s,-.22,z),(1.06*s,-.22,z-.24),.03,'silk',taper=2.2)
    finish('sword_rack',-2,-4)


def pine():
    # A wind-broken snag for the edge of the garden. Living trees come from Flora.
    rng = random.Random(64)
    trunk = [(0,0,-.05),(.12,0,.48),(.27,.03,1.83),(-.17,.18,3.35),
             (-.06,.2,4.84),(.59,.22,6.27),(.51,.2,7.36)]
    rings = []
    for (x,y,z),radius in zip(trunk,(.5,.28,.21,.17,.13,.083,.045)):
        rings.append([(x+radius*cos(i*tau/9),y+radius*sin(i*tau/9),z+rng.uniform(-.06,.06)) for i in range(9)])
    skin(rings,'bark')
    for i in range(6):
        beam((.9*cos(i),.9*sin(i),.015),(.1,0,.51),.056,'bark',taper=3)
    for i in range(15):
        h = 1.35+i*.39
        for start,end in zip(trunk,trunk[1:]):
            if start[2] <= h <= end[2]:
                p = Vector(start).lerp(Vector(end),(h-start[2])/(end[2]-start[2]))
                break
        a = i*2.4
        width = .107-.004*i
        for j in range(4):
            a += rng.uniform(-.47,.47)
            length = rng.uniform(.26,.65)*(1-i*.035)
            q = p+Vector((cos(a),sin(a),rng.uniform(-.2,.39)+j*.17))*length
            beam(p,q,width,'bark',taper=.61)
            if j:
                for side in SIDES:
                    b = a+side*.93
                    r = q+Vector((cos(b),sin(b),rng.uniform(.24,1.6)))*length*.64
                    beam(q,r,width*.64,'bark',taper=.09)
            p,width = q,width*.61
    finish('pine',-9,-6)


def export():
    bpy.ops.object.select_all(action='DESELECT')
    for obj, loc in parts:
        obj.location = (0,0,0)
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.export_scene.gltf(filepath=str(OUT / (obj.name+'.glb')), use_selection=True,
                                  export_format='GLB', export_animations=False, export_cameras=False)
        obj.select_set(False)
        obj.location = loc



if '--export-only' in sys.argv:
    # Batch mode reads the artist's saved layout without overwriting the .blend.
    bpy.ops.wm.open_mainfile(filepath=str(SOURCE))
    for obj in bpy.context.scene.objects:
        if obj.type == 'MESH' and (OUT / (obj.name+'.glb')).is_file():
            parts.append((obj, obj.location.copy()))
    assert parts, 'No matching courtyard modules'
    export()
elif __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for key, col in PALETTE.items():
        mat = bpy.data.materials.new(key)
        mat.diffuse_color = [pow(v/255,2.2) for v in bytes.fromhex(col)]+[1]
        mat.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value = mat.diffuse_color
        mat.use_backface_culling = True
    buildings()
    props()
    pine()
    export()
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE))
