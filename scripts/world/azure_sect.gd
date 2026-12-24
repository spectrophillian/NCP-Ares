class_name AzureSect
extends Builder
## Alternative architecture for World._sect. All positions use the existing plateau
## coordinates so the NPCs, zones, staircase and perimeter stay in the same place.
const FLOOR := Terrain.SECT_H + .15
const KIT := "res://scenes/prefabs/courtyard/"

func _piece(id: String, p: Vector3, yaw := 0.0, size := 1.0) -> Node3D:
	var scene: PackedScene = load(KIT + id + ".tscn")
	var item: Node3D = scene.instantiate()
	item.transform = xf(p, yaw, Vector3.ONE * size)
	root.add_child(item, true)
	return item

func paifang(pos: Vector3, yaw: float, w := 10.0, h := 7.5, plaque := true) -> void:
	# Leave the foot gate over the sloping terrain. The upper gate spans the wall opening.
	if pos.z > Terrain.STAIR_TOP.y:
		super(pos, yaw, w, h, plaque)
		return
	var gate := _piece("gate", pos, yaw, 1.88)
	_roof_collision(gate, Vector3.ONE*1.88, pos, yaw)
	for side: int in [-1, 1]:
		_piece("lantern", pos + Vector3(side*4.42, 8, 1.92), yaw, 1.45)
		_piece("standard", pos + Vector3(side*6.2, .15, -.9), yaw, 1.46)

func great_censer(p: Vector3) -> void:
	_piece("censer", p, 0, 1.86)

func lantern_post(p: Vector3) -> void:
	_piece("path_light", p, 0, 1.16)
	Glow.add(p + Vector3.UP*1.78, Color("ffb070"), 1.0)

## Extract just the two-sided tile shells. Sword riders can land on the swept
## eaves without a large invisible box blocking the walkway below them.
func _roof_collision(item: Node3D, size: Vector3, pos: Vector3, yaw: float) -> void:
	var model: MeshInstance3D = item.get_node("Model").find_children("*", "MeshInstance3D", true, false)[0]
	var faces := PackedVector3Array()
	for i in model.mesh.get_surface_count():
		if model.mesh.surface_get_material(i).resource_name != "tile": continue
		var arrays := model.mesh.surface_get_arrays(i)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for index in arrays[Mesh.ARRAY_INDEX]:
			faces.append(vertices[index]*size)
	var shell := ConcavePolygonShape3D.new()
	shell.set_faces(faces)
	shell.backface_collision = true
	shapes.append([shell, xf(pos,yaw)])

func hall(pos: Vector3, yaw: float, hw: float, hd: float, h := 5.0, tiers := 1, open := false, lanterns := true) -> void:
	var basis := Basis(Vector3.UP, yaw)
	if tiers == 1:
		# Keep the lower ridgelines along the rim and give each porch a pair of censers.
		# Pull the dormitory corners back inside the curvature of the outer wall.
		if absf(pos.x) > 70: pos.x -= signf(pos.x)*4.0
		if pos.z < -230: pos.z += 2.0
		super(pos, yaw, hw, hd, h, tiers, open, false)
		for s: int in [-1, 1]:
			_piece("lantern", pos + basis * Vector3(s*hw*.55, h+1.63, hd+.54), yaw)
			_piece("censer", pos + basis * Vector3(s*(hw-.6), 1.29, hd+.62), yaw, .72)
		return

	var great := hw > 12
	var size := Vector3(2.55, 1.86, 2.82) if great else Vector3(1.48, 1.32, 1.96)
	var base := pos + Vector3.UP*1.29
	var width := 10.0 if great else 5.6
	platform(pos, yaw, hw+1.6, hd+1.6, 1.8)
	steps(pos + basis * Vector3(0, .15, hd+1.6), yaw, width, 1.05, 2.6)
	# Scale just the imported visual. Rebuild the footprint at real dimensions for Jolt.
	var building := _piece("hall", base, yaw)
	var body := building.get_node("Body")
	building.remove_child(body)
	body.free()
	building.get_node("Model").scale = size
	_roof_collision(building, size, base, yaw)
	var upper := BoxShape3D.new()
	upper.size = Vector3(8.56, 2.85, 4.72)*size
	shapes.append([upper, xf(base + Vector3.UP*5.84*size.y, yaw)])
	var solid := BoxShape3D.new()
	solid.size = Vector3(8.55, 4.25, 4.3)*size
	shapes.append([solid, xf(base + basis*(Vector3(0, 2.125, -.4)*size), yaw)])
	for x: float in [-4.2, -1.4, 1.4, 4.2]:
		var foot := base + basis*(Vector3(x, 0, 2.45)*size)
		var post := CylinderShape3D.new()
		post.height = 4.25*size.y
		post.radius = .29*size.x
		shapes.append([post, xf(foot + Vector3.UP*post.height*.5)])
		_piece("lantern", base + basis*(Vector3(x, 4.18, 3.04)*size), yaw, size.y*.87)
	for s: int in [-1, 1]:
		_piece("standard", base + basis*Vector3(s*(hw-.25), 0, hd+.75), yaw, 1.32)
		_piece("censer", base + basis*Vector3(s*(width*.5+1), 0, hd+.3), yaw, 1.12)
		# Low rails along the platform with the entire stair landing open.
		for j in 5:
			var x := lerpf(width*.5+.35, hw+1.25, j/4.0)
			box(Vector3(.39, 1.04, .39), base + basis*Vector3(s*x, .49, hd+1.27), Mats.stone(), yaw)
			if j == 0: continue
			var span := (hw+.9-width*.5)/4
			box(Vector3(span,.18,.21), base + basis*Vector3(s*(x-span*.5),.72,hd+1.27), Mats.wall_stone(), yaw)

## A paved lane with stone borders. The paths are flush overlays on the original
## walkable floor so cross traffic never catches on a paving joint.
func _lane(a: Vector2, b: Vector2, width: float, level: float) -> void:
	var center := (a+b)*.5
	var yaw := atan2(b.x-a.x, b.y-a.y)
	var length := a.distance_to(b)
	var p := Vector3(center.x, FLOOR+level-.06, center.y)
	box(Vector3(width,.12,length), p, Mats.stone(), yaw, false)
	for s: int in [-1, 1]:
		var shift := Basis(Vector3.UP,yaw)*Vector3(s*(width*.5+.14),.006,0)
		box(Vector3(.27,.12,length),p+shift,Mats.wall_stone(),yaw,false)

func _gallery(x: float, z: float, yaw: float, bays: int) -> void:
	var center := Vector3(x,FLOOR,z)
	var basis := Basis(Vector3.UP,yaw)
	var length := 3.8*bays
	box(Vector3(length+1,.18,4),center,Mats.stone(),yaw,false)
	for s: int in [-1,1]:
		box(Vector3(length+.8,.24,.24),center+basis*Vector3(0,3.54,s*1.55),Mats.lacquer(),yaw,false)
		for i in bays+1:
			var foot := center+basis*Vector3(3.8*i-length*.5,0,s*1.55)
			cyl(.165,.19,3.62,foot+Vector3.UP*1.81,Mats.dark_wood(),10)
			box(Vector3(.6,.44,.6),foot+Vector3.UP*.22,Mats.wall_stone(),yaw,false)
			box(Vector3(.68,.21,.76),foot+Vector3.UP*3.71,Mats.lacquer(),yaw,false)
			if s == 1 and (i == 0 or i == bays):
				_piece("lantern",foot + basis*Vector3(0,3.81,.5),yaw,.81)
	roof(center+Vector3.UP*3.88,yaw,length*.5+1.22,2.7,1.53,.81)

func _garden(trees: Flora, x: float, z: float, size: Vector2, kind: String, autumn := false) -> void:
	var p := Vector3(x,FLOOR,z)
	var soil := Mats.pbr("forest_leaves_02", 4, Color("a89e75"))
	box(Vector3(size.x,.18,size.y),p,soil,0,false)
	for side: int in [-1,1]:
		box(Vector3(size.x+.34,.47,.3),p+Vector3(0,.1,side*size.y*.5),Mats.wall_stone())
		box(Vector3(.3,.47,size.y),p+Vector3(side*size.x*.5,.1,0),Mats.wall_stone())
	var tree := trees.tree(kind, p+Vector3.UP*.08, .89 if kind=="pine" else 1.68, Color("d69539"), .76 if autumn else 0.0) as MeshInstance3D
	tree.lod_bias = 2.5
	var shrubs: Mesh = load("res://assets/models/trees/shrub_02_01.res")
	var group := []
	for i in 7:
		var a := i*2.4
		var place := p+Vector3(sin(a)*size.x*.36,.08,cos(a)*size.y*.36)
		group.append(xf(place,a,Vector3.ONE*(1.15+.22*(i%3))))
	trees.scatter_mm(shrubs,group,105,false)
	for i in 4:
		var a := i*2.4
		var stone := p+Vector3(cos(a)*size.x*.32,.13,sin(a)*size.y*.33)
		var m := SphereMesh.new()
		m.radial_segments = 7
		m.rings = 3
		mesh(m,Mats.pbr("rocky_terrain_02",2.5),xf(stone,a,Vector3(1.85,.29+.17*i,1.13),.12,-.14))

func pagoda(pos: Vector3, tiers := 7, w := 6.0) -> void:
	super(pos,tiers,w)
	var y := .8
	for i in tiers:
		var half := w*pow(.88,i)
		var height := 3.2-i*.18
		for k in 4:
			var yaw := k*PI*.5
			var side := Basis(Vector3.UP,yaw)
			var p := pos+side*Vector3(0,y+height*.42,half+.09)
			for j in range(-2,3):
				box(Vector3(.083,height*.66,.08),p+side*Vector3(j*half*.108,0,0),Mats.lacquer(),yaw,false)
			for j: int in [-1,1]:
				box(Vector3(half*.73,.086,.093),p+Vector3.UP*j*height*.22,Mats.lacquer(),yaw,false)
			if i in [0,2,4,6]:
				var lamp := p+side*Vector3(half*.67,height*.53,.36)
				_piece("lantern",lamp,yaw,.7).get_node("Light").hide()
				Glow.add(lamp-Vector3.UP*.45,Color("d65a39"),.58)
		y += height+1

func _pond() -> void:
	# Two pockets of floating leaves clear of the bridge and its approaches.
	var jade := Mats.plain(Color("45563d"),.9)
	var petal := Mats.plain(Color("b69680"),.87)
	var rng := RandomNumberGenerator.new()
	rng.seed = 420
	for i in 45:
		var cluster := Vector3(64,FLOOR+.49,-182) if i<26 else Vector3(76,FLOOR+.49,-186)
		var p := cluster + Vector3(rng.randf_range(-2.2,2.2),rng.randf_range(0,.026),rng.randf_range(-3.3,3.3))
		var r := rng.randf_range(.24,.58)
		cyl(r,r,.034,p,jade,8,false)
		if i%6 == 0:
			cyl(.19,.07,.17,p+Vector3.UP*.11,petal,7,false)

func courts() -> void:
	# Dark stone roundels under the censer and both sparring courts.
	for p: Vector2 in [Vector2(0,-168),Vector2(24,-122),Vector2(-24,-122)]:
		var y := FLOOR + (.126 if p.x == 0 else .084)
		var r := 6.6 if p.x == 0 else 8.0
		cyl(r,r,.1,Vector3(p.x,y-.05,p.y),Mats.wall_stone(),48,false)
		cyl(r-.48,r-.48,.1,Vector3(p.x,y-.036,p.y),Mats.court_floor(),48,false)
	# Run the four processional branches out from the array and the inner hall.
	var trees := Flora.new()
	trees.name = "CourtTrees"
	root.add_child(trees)
	for s: int in [-1,1]:
		_lane(Vector2(s*8.6,-140),Vector2(s*69,-140),4.8,.038)
		_lane(Vector2(s*4.3,-184),Vector2(s*55,-184),5.4,.035)
		_lane(Vector2(s*24,-116),Vector2(s*24,-227),4,.059)
		_lane(Vector2(s*4.3,-121),Vector2(s*17,-121),3.7,.029)
		_lane(Vector2(s*24,-158),Vector2(s*38,-158),4.5,.04)
		_lane(Vector2(s*66,-140),Vector2(s*66,-157),3.6,.062)
		_lane(Vector2(s*24,-226),Vector2(s*36,-226),4,.036)
		_gallery(s*24,-167,PI*.5,6)
		_gallery(s*37,-184,0,4)
		_gallery(s*24,-202,PI*.5,5)
		_garden(trees,s*14,-174,Vector2(9,10),"broad",true)
		_garden(trees,s*14,-151,Vector2(7,6),"pine")
		_garden(trees,s*14,-115,Vector2(6,5),"broad")
		_garden(trees,s*40,-130,Vector2(10,6),"broad",true)
		_garden(trees,s*62,-151,Vector2(4,11),"pine")
		_garden(trees,s*38,-201,Vector2(11,10),"pine")
		_garden(trees,s*35,-218,Vector2(9,5),"broad",true)
		for z in [-133,-146,-178,-190]:
			_piece("standard",Vector3(s*9.6,FLOOR,z),0,1.15)
		for x in [18,31,53]:
			_piece("path_light",Vector3(s*x,FLOOR,-136.6))
		for z in [-196,-208]:
			_piece("path_light",Vector3(s*20,FLOOR,z))
		# The eastern training yard faces the disciples' practice court.
		_piece("sword_rack",Vector3(24+s*7.7,FLOOR,-122),-s*PI*.5,1.28)
		_piece("sword_rack",Vector3(-24+s*7.7,FLOOR,-124),-s*PI*.5,1.28)
		for x in [16,24,32]:
			_piece("meditation",Vector3(s*x,FLOOR,-214))
	# Pagoda grove in the west and a bridge across the eastern pond.
	_lane(Vector2(-55,-184),Vector2(-76,-197),4.2,.047)
	_lane(Vector2(55,-184),Vector2(59,-184),4.2,.047)
	_pond()
	bridge(Vector3(70,FLOOR,-172),Vector3(70,FLOOR+.25,-196.5),3.3,2.18)
	_lane(Vector2(50,-173),Vector2(70,-173),3,.064)
	_lane(Vector2(50,-173),Vector2(50,-184),3,.049)
	for z in [-174,-193]:
		for side: int in [-1,1]:
			_piece("path_light",Vector3(70+side*2.7,FLOOR,z))
	_garden(trees,84,-180,Vector2(5,11),"broad",true)
	_garden(trees,-82,-181,Vector2(9,15),"pine")
	_garden(trees,-59,-201,Vector2(7,9),"broad",true)
	steps(Vector3(-76,FLOOR,-198),0,4,.65,1.8)
	for s: int in [-1,1]:
		_piece("standard",Vector3(-76+s*3,FLOOR,-197),0,1.18)
		_piece("path_light",Vector3(-76+s*4,FLOOR,-195))
	# A broken screen of trees around the perimeter, leaving sight lines to the towers.
	for p: Vector2 in [Vector2(-87,-165),Vector2(-65,-132),Vector2(-47,-221),
			Vector2(84,-165),Vector2(45,-221),Vector2(68,-133),
			Vector2(-10,-242),Vector2(10,-242),Vector2(-46,-118),Vector2(46,-118)]:
		trees.tree("pine",Vector3(p.x,FLOOR,p.y),trees.rng.randf_range(.74,1.08))
	# Five-bay north arcade overlooking the quiet rear court.
	_gallery(0,-235,0,5)
	_lane(Vector2(-24,-226),Vector2(24,-226),4,.047)
	_lane(Vector2(0,-218),Vector2(0,-239),4,.054)
