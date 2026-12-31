extends Node3D
## Builds the v0.1 map: village (west) -> highway -> Patna (east), Ganga to the south.
## Units are metres. The main road runs along the X axis.

const Kit = preload("res://scripts/kit.gd")
const Human = preload("res://scripts/human.gd")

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


func _ready() -> void:
	rng.seed = 1912
	_ground()
	_roads()
	_village()
	_highway()
	_city()
	_trees()


func _ground() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.seamless = true
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.36, 0.44, 0.2))
	ramp.set_color(1, Color(0.6, 0.55, 0.33))
	tex.color_ramp = ramp
	var grass := StandardMaterial3D.new()
	grass.albedo_texture = tex
	grass.uv1_scale = Vector3(60, 60, 1)
	grass.roughness = 1.0
	_flat(Vector2(450, 0), Vector2(2600, 1800), 0.0, grass)
	Kit.solid(self, Vector3(2600, 2, 1800), Vector3(450, -1, 0))
	# Ganga and its sandy banks.
	_flat(Vector2(450, 340), Vector2(2600, 200), 0.10, Kit.mat(Color(0.24, 0.42, 0.45), 0.12, 0.2))
	_flat(Vector2(450, 236), Vector2(2600, 16), 0.06, Kit.mat(Color(0.76, 0.68, 0.48)))
	_flat(Vector2(450, 446), Vector2(2600, 20), 0.12, Kit.mat(Color(0.76, 0.68, 0.48)))
	# Invisible map limits.
	var cx := (WEST + EAST) / 2.0
	var cz := (NORTH + SOUTH) / 2.0
	Kit.solid(self, Vector3(EAST - WEST, 40, 2), Vector3(cx, 20, NORTH))
	Kit.solid(self, Vector3(EAST - WEST, 40, 2), Vector3(cx, 20, SOUTH))
	Kit.solid(self, Vector3(2, 40, SOUTH - NORTH), Vector3(WEST, 20, cz))
	Kit.solid(self, Vector3(2, 40, SOUTH - NORTH), Vector3(EAST, 20, cz))


func _flat(center: Vector2, size: Vector2, y: float, material: Material) -> void:
	var p := PlaneMesh.new()
	p.size = size
	var node := Kit.mesh(self, p, Vector3(center.x, y, center.y), material)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _road(a: Vector2, b: Vector2, width: float, dirt := false) -> void:
	roads.append([a, b, width])
	var length := a.distance_to(b)
	var along_x := absf(b.x - a.x) > absf(b.y - a.y)
	var mid := (a + b) / 2.0
	var size := Vector2(length, width) if along_x else Vector2(width, length)
	var y := 0.06 if along_x else 0.05
	_flat(mid, size, y, Kit.mat(Color(0.55, 0.42, 0.28) if dirt else Color(0.17, 0.17, 0.18)))
	if dirt:
		return
	var dashes: Array[Transform3D] = []
	var step := (b - a).normalized()
	var d := 6.0
	while d < length - 6.0:
		var p := a + step * d
		dashes.append(Transform3D(Basis(Vector3.UP, 0.0 if along_x else PI / 2), Vector3(p.x, 0.09, p.y)))
		d += 9.0
	var dash := PlaneMesh.new()
	dash.size = Vector2(3.5, 0.18)
	Kit.scatter(self, dash, Kit.mat(Color(0.92, 0.9, 0.8)), dashes)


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
	Kit.cyl(self, 14, 14, 0.1, Vector3(-20, 0.04, 56), Kit.mat(Color(0.24, 0.42, 0.42), 0.1))
	# Dairy with milk cans.
	_stall(Vector3(-80, 0, -10), "SUDHIR DAIRY", Color(0.3, 0.5, 0.8))
	for k in 5:
		Kit.cyl(self, 0.16, 0.24, 0.7, Vector3(-84 + k * 0.6, 0.35, -6.8), Kit.mat(Color(0.75, 0.77, 0.8), 0.3, 0.8))
	_stall(Vector3(28, 0, -11), "CHAI - LITTI CHOKHA", Color(0.85, 0.35, 0.15))
	# Hand pump.
	Kit.cyl(self, 0.09, 0.09, 1.2, Vector3(-9, 0.6, -10), Kit.mat(Color(0.2, 0.4, 0.3)))
	Kit.box(self, Vector3(0.08, 0.08, 0.9), Vector3(-9, 1.2, -9.7), Kit.mat(Color(0.2, 0.4, 0.3)), Vector3(0.4, 0, 0))
	for p in [Vector3(-50, 0, -34), Vector3(54, 0, 36), Vector3(-96, 0, 34)]:
		Kit.cyl(self, 0.2, 2.4, 3.2, p + Vector3(0, 1.6, 0), Kit.mat(Color(0.8, 0.66, 0.32)))
		Kit.solid(self, Vector3(3.4, 3, 3.4), p + Vector3(0, 1.5, 0))
	for p in [Vector3(-48, 0, 12), Vector3(50, 0, -28), Vector3(-100, 0, 9)]:
		_cow(p)
	var clothes := [Color(0.9, 0.5, 0.1), Color(0.7, 0.15, 0.3), Color(0.2, 0.45, 0.6), Color(0.9, 0.9, 0.85)]
	var spots := [Vector3(26, 0, -7.5), Vector3(30, 0, -7.2), Vector3(-77, 0, -7), Vector3(12, 0, 12), Vector3(-10.4, 0, -8.8), Vector3(-44, 0, 8)]
	for n in spots.size():
		_npc(spots[n], clothes[n % clothes.size()], n * 1.3)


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
	var m := Kit.mat(wall)
	Kit.box(self, Vector3(w, 3.2, d), p + Vector3(0, 1.6, 0), m)
	Kit.solid(self, Vector3(w, 5, d), p + Vector3(0, 2.5, 0))
	if rng.randf() < 0.6:
		var roof := PrismMesh.new()
		roof.size = Vector3(d + 1.4, 1.8, w + 1.0)
		Kit.mesh(self, roof, p + Vector3(0, 4.1, 0), Kit.mat(Color(0.6, 0.27, 0.17)), Vector3(0, PI / 2, 0))
	else:
		Kit.box(self, Vector3(w + 0.5, 0.25, d + 0.5), p + Vector3(0, 3.3, 0), Kit.mat(Color(0.7, 0.68, 0.62)))
		Kit.cyl(self, 0.6, 0.6, 1.1, p + Vector3(w * 0.3, 3.95, 0), Kit.mat(Color(0.12, 0.12, 0.13)))
	Kit.box(self, Vector3(w, 0.35, 1.4), p + Vector3(0, 0.17, face * (d / 2 + 0.7)), Kit.mat(wall.darkened(0.3)))
	Kit.box(self, Vector3(1.2, 2.2, 0.1), p + Vector3(0, 1.4, face * (d / 2 + 0.03)), Kit.mat(Color(0.16, 0.36, 0.3)))
	for sx in [-1, 1]:
		Kit.box(self, Vector3(1.0, 0.9, 0.1), p + Vector3(sx * w * 0.3, 1.8, face * (d / 2 + 0.03)), Kit.mat(Color(0.12, 0.14, 0.16)))


func _temple(p: Vector3) -> void:
	var white := Kit.mat(Color(0.95, 0.9, 0.82))
	var saffron := Kit.mat(Color(0.95, 0.5, 0.1))
	Kit.box(self, Vector3(10, 0.6, 10), p + Vector3(0, 0.3, 0), Kit.mat(Color(0.75, 0.5, 0.4)))
	Kit.box(self, Vector3(6, 4, 6), p + Vector3(0, 2.6, 0), white)
	Kit.cyl(self, 0.4, 3.0, 6.0, p + Vector3(0, 7.6, 0), saffron)
	Kit.ball(self, 0.5, p + Vector3(0, 10.8, 0), Kit.mat(Color(0.95, 0.8, 0.3), 0.3, 0.7))
	Kit.box(self, Vector3(1.4, 0.7, 0.05), p + Vector3(0.7, 12.4, 0), saffron)
	Kit.cyl(self, 0.05, 0.05, 2.2, p + Vector3(0, 11.8, 0), white)
	Kit.box(self, Vector3(1.6, 2.6, 0.1), p + Vector3(0, 1.9, -3.03), Kit.mat(Color(0.35, 0.15, 0.1)))
	Kit.solid(self, Vector3(10, 8, 10), p + Vector3(0, 4, 0))


func _stall(p: Vector3, title: String, color: Color) -> void:
	var wood := Kit.mat(Color(0.42, 0.28, 0.17))
	Kit.box(self, Vector3(4.6, 1.0, 1.2), p + Vector3(0, 0.5, 1.0), wood)
	Kit.box(self, Vector3(4.6, 2.6, 0.15), p + Vector3(0, 1.3, -1.4), Kit.mat(color.lightened(0.3)))
	for sx in [-2.2, 2.2]:
		Kit.box(self, Vector3(0.12, 2.6, 0.12), p + Vector3(sx, 1.3, 1.6), wood)
	Kit.box(self, Vector3(5.2, 0.12, 4.0), p + Vector3(0, 2.7, 0.2), Kit.mat(color), Vector3(0.1, 0, 0))
	for k in 4:
		Kit.cyl(self, 0.12, 0.1, 0.3, p + Vector3(-1.5 + k, 1.15, 1.0), Kit.mat(Color(0.8, 0.6, 0.3), 0.4, 0.5))
	Kit.text(self, title, p + Vector3(0, 3.1, 2.1), 48, Color(1, 0.95, 0.7))
	Kit.solid(self, Vector3(4.8, 3, 3.2), p + Vector3(0, 1.5, 0))


func _cow(p: Vector3) -> void:
	var hide := Kit.mat(Color(0.92, 0.88, 0.8))
	Kit.box(self, Vector3(0.7, 0.8, 1.7), p + Vector3(0, 1.1, 0), hide)
	Kit.box(self, Vector3(0.4, 0.45, 0.6), p + Vector3(0, 1.6, -1.1), hide)
	for x in [-0.25, 0.25]:
		for z in [-0.65, 0.65]:
			Kit.box(self, Vector3(0.16, 0.8, 0.16), p + Vector3(x, 0.4, z), hide)
		Kit.cyl(self, 0.01, 0.05, 0.35, p + Vector3(x * 0.7, 1.95, -1.05), Kit.mat(Color(0.25, 0.2, 0.18)))
	Kit.solid(self, Vector3(0.8, 1.8, 2.2), p + Vector3(0, 0.9, -0.2))


# --- Highway ---------------------------------------------------------------

func _highway() -> void:
	# Fields on both sides: wheat, mustard, paddy.
	var crop := BoxMesh.new()
	crop.size = Vector3(0.9, 0.8, 0.5)
	var colors := [Color(0.82, 0.7, 0.3), Color(0.9, 0.8, 0.15), Color(0.35, 0.6, 0.22)]
	var n := 0
	for fx in range(130, 600, 80):
		for side in [-1, 1]:
			if fx > 300 and fx < 400 and side == 1:
				continue  # petrol pump
			var spots: Array[Transform3D] = []
			for ix in 32:
				for iz in 18:
					var pos := Vector3(fx + ix * 1.9, 0.35, side * (28 + iz * 2.4))
					pos += Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))
					spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * PI), pos))
			Kit.scatter(self, crop, Kit.mat(colors[n % 3]), spots)
			n += 1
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

func _windows(wall: Color) -> StandardMaterial3D:
	var img := Image.create(32, 32, true, Image.FORMAT_RGB8)
	img.fill(wall)
	img.fill_rect(Rect2i(8, 8, 16, 14), Color(0.16, 0.22, 0.28))
	img.fill_rect(Rect2i(15, 8, 2, 14), wall.darkened(0.3))
	img.fill_rect(Rect2i(6, 22, 20, 2), wall.darkened(0.25))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.28, 0.28, 0.28)
	m.roughness = 0.8
	return m


func _city() -> void:
	var skins: Array[StandardMaterial3D] = []
	for c in [Color(0.87, 0.8, 0.66), Color(0.78, 0.55, 0.42), Color(0.7, 0.76, 0.8), Color(0.9, 0.72, 0.5), Color(0.68, 0.72, 0.6)]:
		skins.append(_windows(c))
	var signs := ["LITTI HOUSE", "MITHAI BHANDAR", "MOBILE SHOP", "KAPDA GHAR", "HOTEL GANGA", "KIRANA STORE", "DAWAI GHAR", "KITAB GHAR", "MAGADH MALL", "BANK"]
	var concrete := Kit.mat(Color(0.62, 0.6, 0.57))
	var idx := 0
	for bx in [685, 775, 865, 955]:
		for bz in [-135, -45, 45, 135]:
			# Pavement for the block.
			_flat(Vector2(bx, bz), Vector2(79, 78), 0.04, Kit.mat(Color(0.5, 0.48, 0.45)))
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
					var w := rng.randf_range(22, 28)
					var d := rng.randf_range(22, 27)
					var h := rng.randf_range(8, 24)
					if rng.randf() < 0.2:
						h += 18
					var p := Vector3(bx + ox, 0, bz + oz)
					Kit.box(self, Vector3(w, h, d), p + Vector3(0, h / 2, 0), skins[idx % skins.size()])
					Kit.box(self, Vector3(w + 0.6, 0.5, d + 0.6), p + Vector3(0, h + 0.2, 0), concrete)
					Kit.cyl(self, 1.2, 1.2, 2.0, p + Vector3(5, h + 1.4, 4), Kit.mat(Color(0.12, 0.12, 0.13)))
					Kit.solid(self, Vector3(w, h, d), p + Vector3(0, h / 2, 0))
					# Shop front on the side facing the street.
					var face := signf(oz)
					var fz: float = face * (d / 2 + 0.1)
					var tint := Color.from_hsv(rng.randf(), 0.6, 0.6)
					Kit.box(self, Vector3(w * 0.9, 3.0, 0.2), p + Vector3(0, 1.5, fz), Kit.mat(Color(0.3, 0.3, 0.33), 0.5, 0.3))
					Kit.box(self, Vector3(w * 0.9, 1.1, 0.5), p + Vector3(0, 3.7, fz), Kit.mat(tint))
					Kit.text(self, signs[idx % signs.size()], p + Vector3(0, 3.7, fz + face * 0.3), 80, Color.WHITE, 0.0 if face > 0 else PI)
					idx += 1
	_stall(Vector3(775, 0, -9.5), "GUPTA JI CHAI", Color(0.85, 0.25, 0.2))
	_npc(Vector3(773.5, 0, -7), Color(0.9, 0.85, 0.7), PI)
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
		Kit.box(self, Vector3(300, 0.9 - s * 0.16, 1.6), Vector3(820, 0.45 - s * 0.08, 226 + s * 1.6), Kit.mat(Color(0.75, 0.55, 0.42)))
	Kit.solid(self, Vector3(300, 0.9, 8), Vector3(820, 0.45, 229))
	Kit.text(self, "GANGA GHAT", Vector3(820, 3, 224), 120, Color(1, 0.9, 0.6), PI)


func _park(p: Vector3) -> void:
	_flat(Vector2(p.x, p.z), Vector2(70, 70), 0.05, Kit.mat(Color(0.3, 0.5, 0.2)))
	Kit.cyl(self, 3, 4, 1.2, p + Vector3(0, 0.6, 0), Kit.mat(Color(0.7, 0.6, 0.55)))
	Kit.cyl(self, 0.5, 0.9, 12, p + Vector3(0, 7, 0), Kit.mat(Color(0.85, 0.75, 0.65)))
	Kit.solid(self, Vector3(6, 6, 6), p + Vector3(0, 3, 0))
	Kit.text(self, "BADA MAIDAN", p + Vector3(0, 2.5, -30), 100, Color(1, 1, 0.8), PI)
	for a in 10:
		_tree_spots.append(p + Vector3(cos(a * TAU / 10), 0, sin(a * TAU / 10)) * 26)


func _station(p: Vector3) -> void:
	var red := Kit.mat(Color(0.7, 0.32, 0.22))
	var cream := Kit.mat(Color(0.93, 0.87, 0.72))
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
	Kit.mesh(self, dome, p, Kit.mat(Color(0.88, 0.8, 0.62)))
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
	var trunks: Array[Transform3D] = []
	var crowns: Array[Transform3D] = []
	var body := StaticBody3D.new()
	add_child(body)
	var shape := CylinderShape3D.new()
	shape.radius = 0.4
	shape.height = 4
	for p in _tree_spots:
		var s := rng.randf_range(0.8, 1.5)
		var turn := rng.randf() * TAU
		trunks.append(Transform3D(Basis().scaled(Vector3.ONE * s), p + Vector3(0, 1.7 * s, 0)))
		for c in 3:
			var off := Vector3(cos(turn + c * 2.1), 0.5 * c, sin(turn + c * 2.1)) * s
			crowns.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * s), p + Vector3(0, 4.0 * s, 0) + off))
		var col := CollisionShape3D.new()
		col.shape = shape
		col.position = p + Vector3(0, 2, 0)
		body.add_child(col)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.22
	trunk.bottom_radius = 0.36
	trunk.height = 3.4
	trunk.radial_segments = 7
	Kit.scatter(self, trunk, Kit.mat(Color(0.36, 0.26, 0.18)), trunks)
	var crown := SphereMesh.new()
	crown.radius = 1.8
	crown.height = 3.0
	crown.radial_segments = 9
	crown.rings = 5
	Kit.scatter(self, crown, Kit.mat(Color(0.2, 0.4, 0.15)), crowns)
