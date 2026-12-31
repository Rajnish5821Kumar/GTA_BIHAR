extends Node3D
## Builds the v0.1 map: village (west) -> highway -> Patna (east), Ganga to the south.
## Units are metres. The main road runs along the X axis.

const Kit = preload("res://scripts/kit.gd")
const Human = preload("res://scripts/human.gd")
const Models = preload("res://scripts/models.gd")

const WEST := -160.0
const EAST := 1060.0
const NORTH := -260.0
const SOUTH := 236.0
const HOME := Vector3(-20, 0, -8)
const CHACHA := Vector3(2, 0, -8.5)
const DAIRY := Vector3(-80, 0, -3)
const CHAI_SHOP := Vector3(775, 0, -3)
const BIKE_SPOT := Vector3(7, 0.1, -5.5)
const PUMP := Vector3(350, 0, 11)

var roads: Array = []  # [from: Vector2, to: Vector2, width] - also used by the minimap
var night_lights: Array[Light3D] = []
var rng := RandomNumberGenerator.new()
var _tree_spots: Array[Vector3] = []
var speakers := {}  # people who have lines: "dairy", "gupta"
var facades: Array[StandardMaterial3D] = []
var _river: ShaderMaterial
var _blocked: Array[Rect2] = []  # no grass inside these


func _ready() -> void:
	rng.seed = 1912
	_ground()
	_roads()
	_village()
	_highway()
	_city()
	_trees()
	_grass()
	Kit.merge(self, 48.0)


func _ground() -> void:
	_flat(Vector2(450, 0), Vector2(2600, 1800), 0.0, Kit.ground("grass", 4.5, Color(0.86, 0.9, 0.74), "dirt"))
	Kit.solid(self, Vector3(2600, 2, 1800), Vector3(450, -1, 0))
	# Ganga and its sandy banks.
	_flat(Vector2(450, 340), Vector2(2600, 200), 0.10, _water())
	_flat(Vector2(450, 236), Vector2(2600, 16), 0.06, Kit.ground("dirt", 3.5, Color(1.0, 0.98, 0.94)))
	_flat(Vector2(450, 446), Vector2(2600, 20), 0.12, Kit.ground("dirt", 3.5, Color(1.0, 0.98, 0.94)))
	# Invisible map limits.
	var cx := (WEST + EAST) / 2.0
	var cz := (NORTH + SOUTH) / 2.0
	Kit.solid(self, Vector3(EAST - WEST, 40, 2), Vector3(cx, 20, NORTH))
	Kit.solid(self, Vector3(EAST - WEST, 40, 2), Vector3(cx, 20, SOUTH))
	Kit.solid(self, Vector3(2, 40, SOUTH - NORTH), Vector3(WEST, 20, cz))
	Kit.solid(self, Vector3(2, 40, SOUTH - NORTH), Vector3(EAST, 20, cz))


func _water() -> ShaderMaterial:
	if _river == null:
		_river = ShaderMaterial.new()
		_river.shader = load("res://shaders/water.gdshader")
		_river.set_shader_parameter("waves", Kit.tex("water_n"))
	return _river


func _flat(center: Vector2, size: Vector2, y: float, material: Material) -> void:
	var p := PlaneMesh.new()
	p.size = size
	var node := Kit.mesh(self, p, Vector3(center.x, y, center.y), material)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 0.0


func _road(a: Vector2, b: Vector2, width: float, dirt := false) -> void:
	roads.append([a, b, width])
	var length := a.distance_to(b)
	var along_x := absf(b.x - a.x) > absf(b.y - a.y)
	var mid := (a + b) / 2.0
	var size := Vector2(length, width) if along_x else Vector2(width, length)
	var y := 0.06 if along_x else 0.05
	_flat(mid, size, y, Kit.ground("dirt", 3.0, Color(0.86, 0.8, 0.74)) if dirt else Kit.ground("asphalt", 3.5, Color(1.15, 1.13, 1.1), "", 0.85))
	if dirt:
		return
	# Dusty shoulders blend the tarmac into the fields.
	if along_x and width > 11.0:
		_flat(Vector2((a.x + 630) / 2.0, mid.y), Vector2(630 - a.x, width + 3.0), 0.035, Kit.ground("dirt", 3.0, Color(0.86, 0.8, 0.74)))
	var dashes: Array[Transform3D] = []
	var step := (b - a).normalized()
	var d := 6.0
	while d < length - 6.0:
		var p := a + step * d
		dashes.append(Transform3D(Basis(Vector3.UP, 0.0 if along_x else PI / 2), Vector3(p.x, 0.09, p.y)))
		d += 9.0
	var dash := PlaneMesh.new()
	dash.size = Vector2(3.5, 0.18)
	Kit.scatter(self, dash, Kit.mat(Color(0.62, 0.6, 0.55)), dashes)


func _roads() -> void:
	_road(Vector2(-150, 0), Vector2(90, 0), 7.0, true)
	_road(Vector2(90, 0), Vector2(1050, 0), 12.0)
	_road(Vector2(-60, -90), Vector2(-60, 90), 5.0, true)
	_road(Vector2(40, -90), Vector2(40, 90), 5.0, true)
	for z in [-180, -90, 90, 180]:
		_road(Vector2(640, z), Vector2(1000, z), 10.0)
	for x in [640, 730, 820, 910, 1000]:
		_road(Vector2(x, -180), Vector2(x, 180), 10.0)


# --- Village ---------------------------------------------------------------

func _village() -> void:
	var walls := [Color(0.72, 0.52, 0.34), Color(0.62, 0.36, 0.26), Color(0.85, 0.78, 0.6), Color(0.45, 0.65, 0.66), Color(0.8, 0.6, 0.65)]
	var i := 0
	for x in [-135, -110, -38, -20, 16, 62, 80]:
		for z in [-19, 19]:
			if x == 16 and z == 19:
				continue  # temple
			_house(Vector3(x, 0, z), walls[i % walls.size()], z < 0)
			i += 1
	for x in [-105, -84, -20, 10, 66]:
		for z in [-52, 52]:
			if x == -20 and z == 52:
				continue  # pond
			_house(Vector3(x, 0, z), walls[i % walls.size()], z < 0)
			i += 1
	Kit.text(self, "Hamar Ghar", HOME + Vector3(0, 3.0, -6.4), 56, Color(1, 0.9, 0.5))
	_temple(Vector3(16, 0, 22))
	# Pond.
	Kit.cyl(self, 15.5, 16, 0.08, Vector3(-20, 0.03, 56), Kit.ground("dirt", 3.0, Color(0.7, 0.62, 0.52)))
	Kit.cyl(self, 14, 14, 0.1, Vector3(-20, 0.05, 56), _water())
	_blocked.append(Rect2(-37, 39, 34, 34))
	# Dairy with milk cans.
	_stall(Vector3(-80, 0, -10), "SUDHIR DAIRY", Color(0.3, 0.5, 0.8))
	for k in 5:
		Kit.cyl(self, 0.16, 0.24, 0.7, Vector3(-84 + k * 0.6, 0.35, -6.8), Kit.mat(Color(0.75, 0.77, 0.8), 0.3, 0.8))
	_stall(Vector3(28, 0, -11), "CHAI - LITTI CHOKHA", Color(0.85, 0.35, 0.15))
	# Hand pump.
	Kit.cyl(self, 0.09, 0.09, 1.2, Vector3(-9, 0.6, -10), Kit.mat(Color(0.2, 0.4, 0.3)))
	Kit.box(self, Vector3(0.08, 0.08, 0.9), Vector3(-9, 1.2, -9.7), Kit.mat(Color(0.2, 0.4, 0.3)), Vector3(0.4, 0, 0))
	for p in [Vector3(-50, 0, -34), Vector3(54, 0, 36), Vector3(-96, 0, 34)]:
		Kit.cyl(self, 0.2, 2.4, 3.2, p + Vector3(0, 1.6, 0), Kit.surface("bark", Color(1.0, 0.95, 0.62).lightened(0.2), 2.0))
		Kit.solid(self, Vector3(3.4, 3, 3.4), p + Vector3(0, 1.5, 0))
	for p in [Vector3(-48, 0, 12), Vector3(50, 0, -28), Vector3(-100, 0, 9)]:
		_cow(p)
	var clothes := [Color(0.9, 0.5, 0.1), Color(0.7, 0.15, 0.3), Color(0.2, 0.45, 0.6), Color(0.9, 0.9, 0.85)]
	var spots := [Vector3(26, 0, -7.5), Vector3(30, 0, -7.2), Vector3(-77, 0, -7), Vector3(12, 0, 12), Vector3(-10.4, 0, -8.8), Vector3(-44, 0, 8)]
	for n in spots.size():
		var npc := _npc(spots[n], clothes[n % clothes.size()], n * 1.3)
		if n == 2:
			speakers["dairy"] = npc


func _npc(pos: Vector3, shirt: Color, yaw := 0.0) -> Node3D:
	var h := Human.new()
	h.shirt = shirt
	h.position = pos
	h.rotation.y = yaw
	add_child(h)
	return h


func _house(p: Vector3, wall: Color, north: bool) -> void:
	var w := rng.randf_range(8.5, 11.0)
	var d := rng.randf_range(7.0, 9.0)
	var face := 1.0 if north else -1.0  # which way the door looks
	var bare_brick := rng.randf() < 0.3  # many village homes are left unplastered
	var m := Kit.surface("brick", Color(0.95, 0.9, 0.88), 1.6) if bare_brick else Kit.surface("plaster", wall.lerp(Color(0.8, 0.76, 0.7), 0.25), 2.6)
	var cement := Kit.surface("concrete", Color(0.8, 0.77, 0.72), 2.5)
	var wood := Kit.mat([Color(0.1, 0.24, 0.2), Color(0.25, 0.14, 0.08), Color(0.12, 0.2, 0.32)][rng.randi() % 3], 0.6)
	var dark := Kit.mat(Color(0.03, 0.035, 0.04), 0.3)
	var front := face * d / 2.0
	_blocked.append(Rect2(p.x - w / 2 - 0.8, p.z - d / 2 - 2.4, w + 1.6, d + 4.8))
	Kit.box(self, Vector3(w, 3.2, d), p + Vector3(0, 1.6, 0), m)
	Kit.box(self, Vector3(w + 0.1, 0.45, d + 0.1), p + Vector3(0, 0.22, 0), cement)
	Kit.solid(self, Vector3(w, 5, d), p + Vector3(0, 2.5, 0))
	if rng.randf() < 0.55:
		var roof := PrismMesh.new()
		roof.size = Vector3(d + 1.6, 1.9, w + 1.0)
		Kit.mesh(self, roof, p + Vector3(0, 4.1, 0), Kit.surface("roof", Color(0.88, 0.8, 0.75), 2.0), Vector3(0, PI / 2, 0))
		Kit.box(self, Vector3(w + 1.0, 0.1, d + 1.5), p + Vector3(0, 3.14, 0), Kit.mat(Color(0.2, 0.13, 0.08)))
	else:
		Kit.box(self, Vector3(w + 0.7, 0.18, d + 0.9), p + Vector3(0, 3.26, 0), cement)
		for side in [-1, 1]:  # parapet
			Kit.box(self, Vector3(w + 0.1, 0.6, 0.14), p + Vector3(0, 3.6, side * d / 2), m)
			Kit.box(self, Vector3(0.14, 0.6, d), p + Vector3(side * w / 2, 3.6, 0), m)
			for z in [-1, 1]:  # iron rods left for the next floor
				Kit.cyl(self, 0.02, 0.02, 0.9, p + Vector3(side * w * 0.48, 4.2, z * d * 0.48), Kit.mat(Color(0.22, 0.12, 0.08)))
		_tank(p + Vector3(w * 0.28, 3.35, -front * 0.4))
	# Raised porch with posts and a tin shade.
	Kit.box(self, Vector3(w, 0.35, 1.5), p + Vector3(0, 0.17, front + face * 0.75), cement)
	Kit.box(self, Vector3(w * 0.96, 0.05, 1.9), p + Vector3(0, 2.75, front + face * 0.9), Kit.mat(Color(0.42, 0.4, 0.38), 0.5, 0.5), Vector3(face * 0.13, 0, 0))
	for sx in [-0.46, 0.0, 0.46]:
		if sx != 0.0:
			Kit.cyl(self, 0.05, 0.06, 2.35, p + Vector3(sx * w, 1.5, front + face * 1.4), Kit.mat(Color(0.3, 0.2, 0.13)))
	Kit.box(self, Vector3(1.35, 2.25, 0.08), p + Vector3(0, 1.45, front + face * 0.02), Kit.mat(Color(0.2, 0.13, 0.08)))
	for sx in [-0.29, 0.29]:
		Kit.box(self, Vector3(0.55, 2.05, 0.1), p + Vector3(sx, 1.42, front + face * 0.03), wood)
		Kit.box(self, Vector3(0.36, 0.75, 0.12), p + Vector3(sx, 1.95, front + face * 0.03), wood)
	for sx in [-1, 1]:
		var at := p + Vector3(sx * w * 0.31, 1.85, front)
		Kit.box(self, Vector3(1.25, 1.15, 0.1), at, wood)
		Kit.box(self, Vector3(1.05, 0.95, 0.12), at, dark)
		for k in 5:
			Kit.box(self, Vector3(0.022, 0.95, 0.02), at + Vector3(-0.42 + k * 0.21, 0, face * 0.07), Kit.mat(Color(0.35, 0.33, 0.3)))
		Kit.box(self, Vector3(1.4, 0.07, 0.25), at + Vector3(0, -0.62, face * 0.08), cement)


func _tank(p: Vector3) -> void:
	Kit.tower(self, [[0, 0.55, 0.55, 0, 1], [0.85, 0.55, 0.55, 0, 1], [1.05, 0.35, 0.35, 0, 1], [1.15, 0.22, 0.22, 0, 1]], Kit.mat(Color(0.025, 0.025, 0.03), 0.45), p)


func _temple(p: Vector3) -> void:
	var white := Kit.surface("plaster", Color(0.98, 0.93, 0.86), 3.0)
	var saffron := Kit.surface("plaster", Color(0.9, 0.42, 0.1), 3.0)
	_blocked.append(Rect2(p.x - 6, p.z - 6, 12, 12))
	Kit.box(self, Vector3(10, 0.6, 10), p + Vector3(0, 0.3, 0), Kit.surface("concrete", Color(0.8, 0.6, 0.52), 2.5))
	Kit.box(self, Vector3(6, 4, 6), p + Vector3(0, 2.6, 0), white)
	# Curved shikhara with ribs and a stone ring near the top.
	Kit.tower(self, [[4.6, 2.9, 2.9, 0, 0.25], [6.0, 2.75, 2.75, 0, 0.3], [7.6, 2.3, 2.3, 0, 0.35], [9.0, 1.6, 1.6, 0, 0.45], [10.1, 0.85, 0.85, 0, 0.7]], saffron, p)
	for side in 4:
		var out := Vector3(0, 0, 1).rotated(Vector3.UP, side * PI / 2)
		Kit.tower(self, [[4.6, 0.9, 0.9, 0, 0.3], [6.6, 0.75, 0.75, 0, 0.4], [8.2, 0.35, 0.35, 0, 0.8]], saffron, p + out * 2.25)
	Kit.tower(self, [[10.0, 0.7, 0.7, 0, 1], [10.15, 1.1, 1.1, 0, 1], [10.35, 1.1, 1.1, 0, 1], [10.5, 0.6, 0.6, 0, 1]], white, p)
	for x in [-2.7, -1.2, 1.2, 2.7]:
		Kit.tower(self, [[0.6, 0.28, 0.28, 0, 1], [0.9, 0.2, 0.2, 0, 1], [3.2, 0.18, 0.18, 0, 1], [3.5, 0.3, 0.3, 0, 0.6]], white, p + Vector3(x, 0, -4.2))
	Kit.box(self, Vector3(6.4, 0.35, 2.2), p + Vector3(0, 3.7, -3.9), white)
	for k in 3:
		Kit.box(self, Vector3(3.2, 0.2, 0.4), p + Vector3(0, 0.1 + k * 0.2, -5.9 + k * 0.4), Kit.surface("concrete", Color(0.8, 0.6, 0.52), 2.5))
	Kit.ball(self, 0.5, p + Vector3(0, 10.8, 0), Kit.mat(Color(0.95, 0.8, 0.3), 0.3, 0.7))
	Kit.box(self, Vector3(1.4, 0.7, 0.05), p + Vector3(0.7, 12.4, 0), saffron)
	Kit.cyl(self, 0.05, 0.05, 2.2, p + Vector3(0, 11.8, 0), white)
	Kit.box(self, Vector3(1.6, 2.6, 0.1), p + Vector3(0, 1.9, -3.03), Kit.mat(Color(0.35, 0.15, 0.1)))
	Kit.solid(self, Vector3(10, 8, 10), p + Vector3(0, 4, 0))


func _stall(p: Vector3, title: String, color: Color) -> void:
	var wood := Kit.surface("bark", Color(1.0, 0.78, 0.6), 1.2)
	_blocked.append(Rect2(p.x - 3, p.z - 2.5, 6, 6))
	Kit.box(self, Vector3(4.6, 1.0, 1.2), p + Vector3(0, 0.5, 1.0), wood)
	Kit.box(self, Vector3(4.6, 2.6, 0.15), p + Vector3(0, 1.3, -1.4), Kit.surface("plaster", color.lightened(0.15), 2.0))
	for sx in [-2.2, 2.2]:
		Kit.box(self, Vector3(0.12, 2.6, 0.12), p + Vector3(sx, 1.3, 1.6), wood)
	Kit.box(self, Vector3(5.2, 0.12, 4.0), p + Vector3(0, 2.7, 0.2), Kit.mat(color), Vector3(0.1, 0, 0))
	for k in 4:
		Kit.cyl(self, 0.12, 0.1, 0.3, p + Vector3(-1.5 + k, 1.15, 1.0), Kit.mat(Color(0.8, 0.6, 0.3), 0.4, 0.5))
	Kit.text(self, title, p + Vector3(0, 3.1, 2.1), 48, Color(1, 0.95, 0.7))
	Kit.solid(self, Vector3(4.8, 3, 3.2), p + Vector3(0, 1.5, 0))


func _tractor(p: Vector3) -> void:
	var red := Models.paint(Color(0.5, 0.05, 0.04))
	var dark := Kit.mat(Color(0.07, 0.07, 0.075), 0.7)
	Kit.hull(self, [[-1.7, 0.27, 0.75, 1.3, 0.4], [-1.6, 0.31, 0.7, 1.4, 0.35], [-0.2, 0.33, 0.7, 1.45, 0.3]], red, p)
	Kit.hull(self, [[-0.3, 0.25, 0.6, 1.0, 0.3], [1.1, 0.28, 0.6, 1.0, 0.3]], dark, p)
	Kit.hull(self, [[0.55, 0.25, 1.05, 1.2, 0.6], [0.95, 0.25, 1.05, 1.2, 0.6], [1.0, 0.25, 1.1, 1.55, 0.5], [1.08, 0.23, 1.1, 1.5, 0.5]], dark, p)
	Kit.cyl(self, 0.035, 0.035, 0.9, p + Vector3(0.2, 1.8, -1.1), dark)
	Kit.cyl(self, 0.2, 0.2, 0.03, p + Vector3(0, 1.5, 0.15), dark, Vector3(0.6, 0, 0))
	for x in [-0.72, 0.72]:
		Models.wheel(self, p + Vector3(x, 0.72, 0.65), 0.74, 0.34)
		Models.wheel(self, p + Vector3(x * 0.8, 0.4, -1.35), 0.4, 0.2)
		Kit.hull(self, [[-0.6, 0.2, 1.35, 1.42, 0.4], [0.0, 0.2, 1.55, 1.62, 0.4], [0.7, 0.2, 1.4, 1.47, 0.4]], red, p + Vector3(x, 0, 0.6))
	Kit.solid(self, Vector3(1.8, 2, 3.4), p + Vector3(0, 1, -0.2))
	_blocked.append(Rect2(p.x - 2, p.z - 3, 4, 6))


func _cow(p: Vector3) -> void:
	var hide := Kit.mat([Color(0.78, 0.73, 0.65), Color(0.42, 0.27, 0.17), Color(0.7, 0.62, 0.52)][int(absf(p.x)) % 3], 0.9)
	var dark := Kit.mat(Color(0.07, 0.06, 0.055), 0.7)
	# Barrel body with the zebu hump, then neck, head and legs.
	Kit.hull(self, [[-0.95, 0.2, 0.95, 1.4, 0.9], [-0.7, 0.3, 0.78, 1.52, 0.85], [-0.2, 0.36, 0.7, 1.45, 0.9], [0.4, 0.37, 0.7, 1.44, 0.9], [0.8, 0.31, 0.82, 1.48, 0.8], [0.98, 0.16, 0.98, 1.4, 0.9]], hide, p)
	Kit.hull(self, [[-0.85, 0.05, 1.4, 1.55, 1], [-0.62, 0.13, 1.35, 1.72, 1], [-0.35, 0.05, 1.38, 1.52, 1]], hide, p)
	Kit.hull(self, [[-1.45, 0.1, 1.3, 1.62, 0.9], [-1.1, 0.14, 1.05, 1.6, 0.9], [-0.75, 0.2, 0.85, 1.5, 0.9]], hide, p)
	Kit.hull(self, [[-1.95, 0.075, 1.2, 1.36, 0.8], [-1.85, 0.09, 1.18, 1.42, 0.8], [-1.6, 0.12, 1.25, 1.66, 0.8], [-1.38, 0.11, 1.35, 1.7, 0.9]], hide, p)
	Kit.hull(self, [[-1.98, 0.06, 1.21, 1.33, 0.8], [-1.93, 0.08, 1.19, 1.36, 0.8]], dark, p)
	for x in [-0.19, 0.19]:
		for z in [-0.68, 0.72]:
			Kit.tower(self, [[0.95, 0.12, 0.15, 0, 1], [0.5, 0.065, 0.075, 0, 1], [0.1, 0.05, 0.055, 0, 1]], hide, p + Vector3(x, 0, z))
			Kit.tower(self, [[0.0, 0.065, 0.075, 0, 1], [0.12, 0.052, 0.058, 0, 1]], dark, p + Vector3(x, 0, z))
		Kit.cyl(self, 0.008, 0.03, 0.34, p + Vector3(x * 0.55, 1.83, -1.45), dark, Vector3(0.2, 0, -x * 1.6))
		Kit.hull(self, [[-0.03, 0.11, -0.04, 0.04, 1], [0.03, 0.09, -0.03, 0.03, 1]], hide, p + Vector3(x * 1.1, 1.58, -1.42), Vector3(0, 0, -x * 2.0))
		Kit.ball(self, 0.018, p + Vector3(x * 0.56, 1.53, -1.66), dark)
	Kit.cyl(self, 0.02, 0.012, 0.85, p + Vector3(0, 0.98, 1.0), hide, Vector3(-0.08, 0, 0))
	Kit.ball(self, 0.05, p + Vector3(0, 0.55, 1.04), dark)
	Kit.solid(self, Vector3(0.8, 1.8, 2.8), p + Vector3(0, 0.9, -0.4))


# --- Highway ---------------------------------------------------------------

func _highway() -> void:
	# Fields on both sides: wheat, mustard, paddy.
	var crops := ["wheat", "mustard", "paddy"]
	var n := 0
	for fx in range(130, 600, 80):
		for side in [-1, 1]:
			if fx > 300 and fx < 400 and side == 1:
				continue  # petrol pump
			_flat(Vector2(fx + 30, side * 49), Vector2(66, 48), 0.02, Kit.ground("dirt", 3.0, Color(0.68, 0.58, 0.48)))
			_blocked.append(Rect2(fx - 3, side * 49 - 24, 66, 48))
			for part in 2:
				var spots: Array[Transform3D] = []
				for ix in 26:
					for iz in 32:
						var pos := Vector3(fx + part * 30.5 + ix * 1.17, 0.0, side * (27 + iz * 1.4))
						pos += Vector3(rng.randf_range(-0.35, 0.35), 0, rng.randf_range(-0.35, 0.35))
						var tall := rng.randf_range(0.85, 1.15)
						spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * PI).scaled(Vector3(1.5, tall, 1.5)), pos))
				Kit.scatter(self, Kit.cards("tuft"), Kit.foliage(crops[n % 3], Color.WHITE, 0.09), spots).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n += 1
	_tractor(Vector3(150, 0, 25))
	# Electric poles.
	var poles: Array[Transform3D] = []
	var arms: Array[Transform3D] = []
	for x in range(100, 640, 40):
		poles.append(Transform3D(Basis(), Vector3(x, 4, -10)))
		arms.append(Transform3D(Basis(), Vector3(x, 7.4, -10)))
	var pole := CylinderMesh.new()
	pole.top_radius = 0.12
	pole.bottom_radius = 0.18
	pole.height = 8.0
	pole.radial_segments = 8
	Kit.scatter(self, pole, Kit.mat(Color(0.6, 0.6, 0.58)), poles)
	var arm := BoxMesh.new()
	arm.size = Vector3(0.12, 0.12, 2.2)
	Kit.scatter(self, arm, Kit.mat(Color(0.35, 0.35, 0.35)), arms)
	# Three sagging wires between the poles.
	var wire := BoxMesh.new()
	wire.size = Vector3(1, 0.025, 0.025)
	var wires: Array[Transform3D] = []
	for x in range(100, 620, 40):
		for z in [-10.9, -10.0, -9.1]:
			for k in 6:
				var a := Vector3(x + k * 40.0 / 6, 7.5 - 0.9 * sin(k * PI / 6), z)
				var b := Vector3(x + (k + 1) * 40.0 / 6, 7.5 - 0.9 * sin((k + 1) * PI / 6), z)
				var dir := b - a
				wires.append(Transform3D(Basis(Vector3(0, 0, 1), atan2(dir.y, dir.x)).scaled_local(Vector3(dir.length(), 1, 1)), (a + b) / 2))
	Kit.scatter(self, wire, Kit.mat(Color(0.05, 0.05, 0.05)), wires, 160.0)
	# Milestones facing drivers heading east.
	for k in 5:
		var mx := 130.0 + k * 110.0
		Kit.box(self, Vector3(0.3, 1.0, 0.7), Vector3(mx, 0.5, 7.5), Kit.mat(Color(0.95, 0.95, 0.9)))
		Kit.text(self, "PATNA\n%d km" % (5 - k), Vector3(mx - 0.2, 1.7, 7.5), 48, Color(1, 0.9, 0.3), -PI / 2)
	# Petrol pump.
	Kit.box(self, Vector3(14, 0.4, 8), PUMP + Vector3(0, 4.6, 4), Kit.mat(Color(0.9, 0.45, 0.1)))
	for sx in [-5, 5]:
		Kit.box(self, Vector3(0.4, 4.6, 0.4), PUMP + Vector3(sx, 2.3, 4), Kit.mat(Color(0.85, 0.85, 0.85)))
		Kit.box(self, Vector3(0.8, 1.6, 0.6), PUMP + Vector3(sx * 0.5, 0.8, 4), Kit.mat(Color(0.2, 0.35, 0.7)))
		Kit.solid(self, Vector3(1.0, 2, 1.0), PUMP + Vector3(sx * 0.5, 1, 4))
		Kit.solid(self, Vector3(0.5, 4, 0.5), PUMP + Vector3(sx, 2, 4))
	Kit.text(self, "PETROL PUMP", PUMP + Vector3(0, 5.4, 0), 90, Color(1, 0.95, 0.8), PI)
	# Gate into Patna.
	for sz in [-9, 9]:
		Kit.box(self, Vector3(1.6, 9, 1.6), Vector3(610, 4.5, sz), Kit.mat(Color(0.8, 0.45, 0.3)))
		Kit.solid(self, Vector3(1.6, 9, 1.6), Vector3(610, 4.5, sz))
	Kit.box(self, Vector3(1.4, 2, 20), Vector3(610, 9.5, 0), Kit.mat(Color(0.85, 0.5, 0.33)))
	Kit.text(self, "PATNA MEIN SWAGAT HAI", Vector3(609.2, 9.5, 0), 110, Color(1, 0.95, 0.8), -PI / 2)


# --- Patna -----------------------------------------------------------------

func _city() -> void:
	var skins: Array[StandardMaterial3D] = []
	for c in [Color(0.98, 0.9, 0.74), Color(0.86, 0.62, 0.5), Color(0.78, 0.84, 0.88), Color(0.98, 0.8, 0.56), Color(0.8, 0.85, 0.7), Color(0.95, 0.94, 0.92)]:
		var skin := Kit.painted("facade", c)
		skin.emission_enabled = true
		skin.emission_texture = Kit.tex("facade_lit")
		skin.emission_energy_multiplier = 0.0
		skins.append(skin)
	facades = skins
	var slabs: Array[Transform3D] = []
	var rails: Array[Transform3D] = []
	var coolers: Array[Transform3D] = []
	var signs := ["LITTI HOUSE", "MITHAI BHANDAR", "MOBILE SHOP", "KAPDA GHAR", "HOTEL GANGA", "KIRANA STORE", "DAWAI GHAR", "KITAB GHAR", "MAGADH MALL", "BANK"]
	var concrete := Kit.mat(Color(0.42, 0.42, 0.41), 0.6, 0.3)
	var idx := 0
	for bx in [685, 775, 865, 955]:
		for bz in [-135, -45, 45, 135]:
			# Pavement for the block.
			_flat(Vector2(bx, bz), Vector2(79, 78), 0.04, Kit.ground("pavement", 4.0, Color(1.15, 1.1, 1.02), "", 0.9))
			if bx == 865 and bz == 45:
				_park(Vector3(bx, 0, bz))
				continue
			if bx == 955 and bz == -45:
				_station(Vector3(bx, 0, bz))
				continue
			if bx == 775 and bz == 135:
				_golghar(Vector3(bx, 0, bz))
				continue
			for ox in [-18, 18]:
				for oz in [-18, 18]:
					var w := 3.6 * rng.randi_range(6, 7)
					var d := 3.6 * rng.randi_range(6, 7)
					var floors := rng.randi_range(3, 6)
					if rng.randf() < 0.2:
						floors += 5
					var h := floors * 3.6
					var p := Vector3(bx + ox, 0, bz + oz)
					Kit.walls(self, Vector3(w, h, d), p, skins[idx % skins.size()])
					var cap := Kit.surface("concrete", Color(0.75, 0.72, 0.68), 3.0)
					Kit.box(self, Vector3(w + 0.5, 0.35, d + 0.5), p + Vector3(0, h, 0), cap)
					for e in [-1, 1]:  # roof parapet
						Kit.box(self, Vector3(w + 0.3, 0.9, 0.2), p + Vector3(0, h + 0.5, e * d / 2), cap)
						Kit.box(self, Vector3(0.2, 0.9, d), p + Vector3(e * w / 2, h + 0.5, 0), cap)
					Kit.box(self, Vector3(4, 2.8, 4), p + Vector3(-4, h + 1.4, -3), cap)
					_tank(p + Vector3(5, h + 0.2, 4))
					_tank(p + Vector3(6.4, h + 0.2, 4))
					Kit.solid(self, Vector3(w, h, d), p + Vector3(0, h / 2, 0))
					# Balconies and air coolers give the flat walls depth.
					var bays := roundi(w / 3.6)
					for fl in range(1, floors):
						for bay in bays:
							var at := p + Vector3((bay - (bays - 1) / 2.0) * 3.6, fl * 3.6, signf(oz) * d / 2)
							var roll := rng.randf()
							if roll < 0.3:
								slabs.append(Transform3D(Basis(), at + Vector3(0, 0.35, signf(oz) * 0.55)))
								rails.append(Transform3D(Basis(), at + Vector3(0, 0.85, signf(oz) * 1.08)))
							elif roll < 0.45:
								coolers.append(Transform3D(Basis(), at + Vector3(0.2, 0.75, signf(oz) * 0.3)))
					# Shop front on the side facing the street.
					var face := signf(oz)
					var fz: float = face * (d / 2 + 0.1)
					var tint := Color.from_hsv(rng.randf(), 0.65, 0.38)
					var shop := QuadMesh.new()
					shop.size = Vector2(w - 0.6, 3.3)
					Kit.mesh(self, shop, p + Vector3(0, 1.65, fz + face * 0.03), Kit.painted("shop", Color.WHITE, Vector3(roundf(w / 7.0), 1, 1)), Vector3(0, 0.0 if face > 0 else PI, 0))
					Kit.box(self, Vector3(w - 0.4, 0.08, 1.5), p + Vector3(0, 3.2, fz + face * 0.7), Kit.mat(tint.darkened(0.35), 0.7), Vector3(face * 0.12, 0, 0))
					Kit.box(self, Vector3(w * 0.9, 1.1, 0.5), p + Vector3(0, 3.7, fz), Kit.mat(tint))
					Kit.text(self, signs[idx % signs.size()], p + Vector3(0, 3.7, fz + face * 0.3), 80, Color.WHITE, 0.0 if face > 0 else PI)
					idx += 1
	var slab := BoxMesh.new()
	slab.size = Vector3(3.2, 0.16, 1.15)
	Kit.scatter(self, slab, Kit.surface("concrete", Color(0.8, 0.77, 0.72), 2.5), slabs)
	var rail := BoxMesh.new()
	rail.size = Vector3(3.2, 0.85, 0.06)
	Kit.scatter(self, rail, Kit.surface("plaster", Color(0.72, 0.66, 0.56), 2.5), rails)
	var cooler := BoxMesh.new()
	cooler.size = Vector3(0.95, 0.65, 0.55)
	Kit.scatter(self, cooler, Kit.mat(Color(0.6, 0.6, 0.57), 0.6), coolers)
	_stall(Vector3(775, 0, -9.5), "GUPTA JI CHAI", Color(0.85, 0.25, 0.2))
	speakers["gupta"] = _npc(Vector3(773.5, 0, -7), Color(0.9, 0.85, 0.7), PI)
	_npc(Vector3(777.4, 0, -6.8), Color(0.3, 0.45, 0.7), 2.0)
	# Street lights; only a few cast real light, to stay fast on phones.
	for x in range(660, 1000, 40):
		for sz in [-1, 1]:
			var p := Vector3(x, 0, sz * 7.0)
			Kit.cyl(self, 0.08, 0.12, 7, p + Vector3(0, 3.5, 0), concrete)
			Kit.box(self, Vector3(0.3, 0.15, 1.8), p + Vector3(0, 7, -sz * 0.8), Kit.mat(Color(1, 0.93, 0.75), 0.5, 0.0, 0.8))
		if x % 80 == 20:
			var l := OmniLight3D.new()
			l.position = Vector3(x, 6.6, 0)
			l.omni_range = 22
			l.light_energy = 2.0
			l.light_color = Color(1, 0.85, 0.6)
			l.distance_fade_enabled = true
			l.distance_fade_begin = 90
			l.visible = false
			add_child(l)
			night_lights.append(l)
	# Ghat steps down to the Ganga.
	for s in 5:
		Kit.box(self, Vector3(300, 0.9 - s * 0.16, 1.6), Vector3(820, 0.45 - s * 0.08, 226 + s * 1.6), Kit.surface("concrete", Color(0.8, 0.62, 0.5), 3.0))
	Kit.solid(self, Vector3(300, 0.9, 8), Vector3(820, 0.45, 229))
	Kit.text(self, "GANGA GHAT", Vector3(820, 3, 224), 120, Color(1, 0.9, 0.6), PI)


func _park(p: Vector3) -> void:
	_flat(Vector2(p.x, p.z), Vector2(70, 70), 0.05, Kit.ground("grass", 4.5, Color(0.9, 1.0, 0.85)))
	Kit.cyl(self, 3, 4, 1.2, p + Vector3(0, 0.6, 0), Kit.mat(Color(0.7, 0.6, 0.55)))
	Kit.cyl(self, 0.5, 0.9, 12, p + Vector3(0, 7, 0), Kit.mat(Color(0.85, 0.75, 0.65)))
	Kit.solid(self, Vector3(6, 6, 6), p + Vector3(0, 3, 0))
	Kit.text(self, "BADA MAIDAN", p + Vector3(0, 2.5, -30), 100, Color(1, 1, 0.8), PI)
	for a in 10:
		_tree_spots.append(p + Vector3(cos(a * TAU / 10), 0, sin(a * TAU / 10)) * 26)


func _station(p: Vector3) -> void:
	var red := Kit.surface("brick", Color(0.95, 0.75, 0.68), 2.0)
	var cream := Kit.surface("plaster", Color(0.95, 0.88, 0.72), 3.0)
	Kit.box(self, Vector3(64, 10, 22), p + Vector3(0, 5, 4), cream)
	Kit.solid(self, Vector3(64, 10, 22), p + Vector3(0, 5, 4))
	for sx in [-28, 0, 28]:
		Kit.box(self, Vector3(8, 15, 8), p + Vector3(sx, 7.5, 13), red)
		Kit.solid(self, Vector3(8, 15, 8), p + Vector3(sx, 7.5, 13))
		Kit.ball(self, 3.6, p + Vector3(sx, 15.4, 13), cream)
	for k in 8:
		Kit.box(self, Vector3(3.4, 4.5, 0.2), p + Vector3(-22.5 + k * 6.4, 2.25, 15.1), Kit.mat(Color(0.15, 0.17, 0.2)))
	Kit.text(self, "PATNA RAILWAY STATION", p + Vector3(0, 8.2, 17.4), 130, Color(1, 0.95, 0.5))


func _golghar(p: Vector3) -> void:
	# Dome landmark inspired by Patna's old granary.
	var dome := SphereMesh.new()
	dome.radius = 17
	dome.height = 27
	dome.is_hemisphere = true
	Kit.mesh(self, dome, p, Kit.surface("plaster", Color(0.88, 0.8, 0.64), 4.0))
	Kit.solid(self, Vector3(26, 20, 26), p + Vector3(0, 10, 0))
	for s in 20:
		var a := s * 0.13 - 2.6
		var r := 17.6 * cos(s / 20.0 * PI / 2) + 0.6
		Kit.box(self, Vector3(1.6, 1.0, 2.6), p + Vector3(cos(a) * r, 0.5 + 27.0 * sin(s / 20.0 * PI / 2) * 0.98, sin(a) * r), Kit.mat(Color(0.7, 0.55, 0.4)), Vector3(0, -a, 0))
	Kit.text(self, "GOLGHAR", p + Vector3(0, 3, -30), 120, Color(1, 0.95, 0.7), PI)


# --- Trees -----------------------------------------------------------------

func _trees() -> void:
	for x in range(100, 630, 26):
		for side in [-1, 1]:
			if side == 1 and absf(x - PUMP.x) < 24:
				continue
			_tree_spots.append(Vector3(x + rng.randf_range(-5, 5), 0, side * rng.randf_range(16, 22)))
	for k in 140:
		var p := Vector3(rng.randf_range(-155, 610), 0, rng.randf_range(80, 215) * (1 if rng.randf() < 0.5 else -1))
		if absf(p.x + 60) > 6 and absf(p.x - 40) > 6:
			_tree_spots.append(p)
	for p in [Vector3(-46, 0, -10), Vector3(-6, 0, 12), Vector3(52, 0, 12), Vector3(-95, 0, -12)]:
		_tree_spots.append(p)
	for k in 90:  # far bank of the river
		_tree_spots.append(Vector3(rng.randf_range(-400, 1400), 0, rng.randf_range(465, 520)))
	_plant()


func _plant() -> void:
	var trunks: Array[Transform3D] = []
	var crowns: Array[Transform3D] = []
	var stems: Array[Transform3D] = []
	var fans: Array[Transform3D] = []
	var body := StaticBody3D.new()
	add_child(body)
	var shape := CylinderShape3D.new()
	shape.radius = 0.4
	shape.height = 4
	for p in _tree_spots:
		var s := rng.randf_range(0.85, 1.5)
		var turn := rng.randf() * TAU
		if p.x < 600.0 and rng.randf() < 0.2:  # taad, the toddy palm of the Bihar plains
			var tall := rng.randf_range(7.5, 11.0)
			stems.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(1, tall, 1)), p + Vector3(0, tall / 2, 0)))
			fans.append(Transform3D(Basis(Vector3.UP, turn), p + Vector3(0, tall, 0)))
		else:
			trunks.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * s), p + Vector3(0, 1.9 * s, 0)))
			for c in 3:
				var off := Vector3(cos(turn + c * 2.1) * 1.05, 0.55 * c, sin(turn + c * 2.1) * 1.05) * s
				var grow := s * rng.randf_range(0.85, 1.1)
				crowns.append(Transform3D(Basis(Vector3.UP, turn + c * 1.7).scaled(Vector3.ONE * grow), p + Vector3(0, 4.1 * s, 0) + off))
		var col := CollisionShape3D.new()
		col.shape = shape
		col.position = p + Vector3(0, 2, 0)
		body.add_child(col)
	var bark := Kit.surface("bark", Color.WHITE, 1.4)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.16
	trunk.bottom_radius = 0.36
	trunk.height = 3.8
	trunk.radial_segments = 9
	Kit.scatter(self, trunk, bark, trunks)
	Kit.scatter(self, Kit.cards("crown"), Kit.foliage("leaves", Color(0.92, 1.0, 0.85), 0.1), crowns)
	var stem := CylinderMesh.new()
	stem.top_radius = 0.17
	stem.bottom_radius = 0.26
	stem.height = 1.0
	stem.radial_segments = 8
	Kit.scatter(self, stem, bark, stems)
	Kit.scatter(self, Kit.cards("palm"), Kit.foliage("paddy", Color(0.75, 0.85, 0.7), 0.12), fans)


## Grass tufts in small patches that fade out with distance.
func _grass() -> void:
	var phone := OS.has_feature("mobile") or OS.has_feature("web")
	var areas: Array[Rect2] = []
	for x in range(-150, 90, 30):
		for z in range(-75, 75, 30):
			areas.append(Rect2(x, z, 30, 30))
	for x in range(90, 620, 30):
		areas.append(Rect2(x, -26, 30, 18))
		areas.append(Rect2(x, 8, 30, 18))
	areas.append(Rect2(832, 12, 66, 66))
	for area in areas:
		var spots: Array[Transform3D] = []
		for k in int(area.get_area() * (0.4 if phone else 0.9)):
			var at := area.position + Vector2(rng.randf(), rng.randf()) * area.size
			if _is_clear(at):
				var tall := rng.randf_range(0.14, 0.4)
				spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * PI).scaled(Vector3(0.6, tall, 0.6)), Vector3(at.x, 0, at.y)))
		if not spots.is_empty():
			Kit.scatter(self, Kit.cards("tuft"), Kit.foliage("tuft", Color(1.5, 1.42, 1.15), 0.05), spots, 45.0 if phone else 75.0).add_to_group("grass")


func _is_clear(at: Vector2) -> bool:
	for r in roads:
		var near := Geometry2D.get_closest_point_to_segment(at, r[0], r[1])
		if near.distance_to(at) < r[2] / 2.0 + 1.2:
			return false
	for b in _blocked:
		if b.has_point(at):
			return false
	return true
