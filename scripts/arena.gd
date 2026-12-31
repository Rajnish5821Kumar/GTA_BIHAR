extends "res://scripts/world.gd"
## One district's own small map: a loop road, its landmark in the middle, a welcome gate,
## houses and scenery. Built from the district's data, so every one is different.

const LIMIT := 158.0

var info := {}
var index := 0
var path := PackedVector2Array()  # the middle of the loop road
var length := 0.0
var road_width := 9.0


func _ready() -> void:
	rng.seed = 7001 + index * 97
	_plan_road()
	_base()
	_ribbon()
	_scenery()
	call("_mark_" + info.landmark)
	Kit.text(self, info.place, Vector3(0, {"golghar": 30, "hill": 22, "factory": 22, "bodhi": 27, "mela": 20, "tomb": 20, "palace": 18.5, "temple": 15.5, "fort": 15}.get(info.landmark, 16), 0), 190, Color(1, 0.93, 0.6), 0.0, true).visibility_range_end = 400.0
	_gate()
	if info.game == "fragile" or (info.hard > 0.5 and info.game in ["race", "delivery"]):
		_obstacles()
	_trees()
	_grass()
	Kit.merge(self, 48.0)


## Closed, smooth loop around the middle. Radius stays between about 74 and 118 m.
func _plan_road() -> void:
	var knots := PackedVector2Array()
	var count := 9 + index % 4
	var stretch := Vector2(rng.randf_range(0.9, 1.12), rng.randf_range(0.9, 1.08))
	for k in count:
		var a := PI / 2 + TAU * k / count + rng.randf_range(-0.09, 0.09)
		knots.append(Vector2(cos(a), sin(a)) * rng.randf_range(84, 108) * stretch)
	for k in count:
		for s in 12:
			path.append(knots[k].cubic_interpolate(knots[(k + 1) % count], knots[k - 1], knots[(k + 2) % count], s / 12.0))
	for k in path.size():
		length += path[k].distance_to(path[(k + 1) % path.size()])
	for k in range(0, path.size(), 2):
		roads.append([path[k], path[(k + 2) % path.size()], road_width])


## Point and direction at a distance along the road (wraps around).
func along(distance: float) -> Array:
	var left := fposmod(distance, length)
	for k in path.size():
		var a := path[k]
		var b := path[(k + 1) % path.size()]
		var step := a.distance_to(b)
		if left <= step:
			return [a.lerp(b, left / step), (b - a).normalized()]
		left -= step
	return [path[0], (path[1] - path[0]).normalized()]


## Where on-foot games are played: the open field between the landmark and the road.
func field(from_middle: float, aside := 0.0) -> Vector3:
	var out := path[0].normalized()
	var p := out * from_middle + Vector2(-out.y, out.x) * aside
	return Vector3(p.x, 0, p.y)


func _base() -> void:
	var tint: Color = {"fields": Color(0.92, 0.94, 0.7), "forest": Color(0.66, 0.8, 0.56), "ponds": Color(0.78, 0.92, 0.7), "city": Color(0.95, 0.88, 0.76),
		"river": Color(0.95, 0.95, 0.78), "tea": Color(0.62, 0.86, 0.55), "hills": Color(1.02, 0.9, 0.7)}[info.scenery]
	_flat(Vector2.ZERO, Vector2(1500, 1500), 0.0, Kit.ground("grass", 4.5, tint, "dirt"))
	Kit.solid(self, Vector3(700, 2, 700), Vector3(0, -1, 0))
	for s in [-1, 1]:
		Kit.solid(self, Vector3(LIMIT * 2, 40, 2), Vector3(0, 20, s * LIMIT))
		Kit.solid(self, Vector3(2, 40, LIMIT * 2), Vector3(s * LIMIT, 20, 0))


func _ribbon() -> void:
	var tar: bool = info.scenery == "city" or info.vehicle == "suv"
	for layer in [[road_width + 2.4, 0.03, Kit.ground("dirt", 3.0, Color(0.86, 0.8, 0.74))], [road_width, 0.06, Kit.ground("asphalt", 3.5, Color(1.15, 1.13, 1.1), "", 0.85)]]:
		if layer[1] > 0.05 and not tar:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := path.size()
		for k in n:
			var quad: Array[Vector3] = []
			for q in [k, (k + 1) % n]:
				var ahead := (path[(q + 1) % n] - path[q - 1]).normalized()
				var side: Vector2 = Vector2(-ahead.y, ahead.x) * layer[0] / 2.0
				quad.append(Vector3(path[q].x - side.x, layer[1], path[q].y - side.y))
				quad.append(Vector3(path[q].x + side.x, layer[1], path[q].y + side.y))
			for v in [0, 2, 1, 1, 2, 3]:
				st.set_normal(Vector3.UP)
				st.set_tangent(Plane(1, 0, 0, 1))
				st.set_uv(Vector2(quad[v].x, quad[v].z))
				st.add_vertex(quad[v])
		var node := Kit.mesh(self, st.commit(), Vector3.ZERO, layer[2])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 0.0
	if tar:
		var dashes: Array[Transform3D] = []
		for d in range(0, int(length), 9):
			var at := along(d)
			dashes.append(Transform3D(Basis(Vector3.UP, -at[1].angle()), Vector3(at[0].x, 0.09, at[0].y)))
		var dash := PlaneMesh.new()
		dash.size = Vector2(3.5, 0.18)
		Kit.scatter(self, dash, Kit.mat(Color(0.62, 0.6, 0.55)), dashes)


func _road_gap(p: Vector2) -> float:
	var best := INF
	for q in path:
		best = minf(best, p.distance_to(q))
	return best


func _scenery() -> void:
	var scene: String = info.scenery
	var walls := [Color(0.72, 0.52, 0.34), Color(0.62, 0.36, 0.26), Color(0.85, 0.78, 0.6), Color(0.45, 0.65, 0.66), Color(0.8, 0.6, 0.65)]
	if scene == "city":
		_town()
	else:
		var homes := 0
		for d in range(20, int(length), 48):
			var at := along(d + rng.randf_range(-8, 8))
			var out: Vector2 = at[0] + at[0].normalized() * rng.randf_range(17, 22)
			if homes < 9 and _road_gap(out) > 14.0 and maxf(absf(out.x), absf(out.y)) < LIMIT - 9 and rng.randf() < 0.75:
				_house(Vector3(out.x, 0, out.y), walls[(homes + index) % walls.size()], out.y < 0)
				homes += 1
	if scene == "river":
		_flat(Vector2(0, 330), Vector2(1500, 340), 0.10, _water())
		_flat(Vector2(0, 156), Vector2(1500, 16), 0.06, Kit.ground("dirt", 3.5, Color(1.0, 0.98, 0.94)))
	elif scene == "ponds":
		for p in [Vector3(-48, 0, 30), Vector3(40, 0, -44), Vector3(-130, 0, -120), Vector3(128, 0, 126)]:
			if p.distance_to(field(42)) < 34.0:
				continue
			Kit.cyl(self, 13.5, 14, 0.08, p + Vector3(0, 0.03, 0), Kit.ground("dirt", 3.0, Color(0.7, 0.62, 0.52)))
			Kit.cyl(self, 12, 12, 0.1, p + Vector3(0, 0.05, 0), _water())
			_blocked.append(Rect2(p.x - 15, p.z - 15, 30, 30))
	elif scene == "hills":
		for k in 11:
			var a := TAU * k / 11 + rng.randf_range(-0.2, 0.2)
			var wide := rng.randf_range(45, 85)
			_mound(Vector3(cos(a), 0, sin(a)) * rng.randf_range(255, 330), wide, wide * rng.randf_range(0.45, 0.8))
	elif scene == "tea":
		var bushes: Array[Transform3D] = []
		for x in range(-150, 151, 4):
			for z in range(-150, 151, 7):
				var p := Vector2(x, z)
				if p.length() > 60 and _road_gap(p) > 9.0 and _is_clear(p) and p.distance_to(path[0]) > 16.0:
					bushes.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(0.75, 0.45, 0.75)), Vector3(x, 0.55, z)))
		Kit.scatter(self, Kit.cards("crown"), Kit.foliage("leaves", Color(0.7, 1.1, 0.6), 0.03), bushes)
	for k in 3:
		var spot := along(length * (k + 0.5) / 3.0)
		var p: Vector2 = spot[0] + spot[0].normalized() * 11.0
		if scene != "city" and _is_clear(p):
			_cow(Vector3(p.x, 0, p.y))
	# People watching beside the road.
	var clothes := [Color(0.9, 0.5, 0.1), Color(0.7, 0.15, 0.3), Color(0.2, 0.45, 0.6), Color(0.9, 0.9, 0.85), Color(0.4, 0.55, 0.3)]
	for k in 6:
		var spot := along(12.0 + k * length / 6.0)
		var p: Vector2 = spot[0] + spot[0].normalized() * 7.4
		_npc(Vector3(p.x, 0, p.y), clothes[(k + index) % 5], atan2(p.x, p.y))


func _town() -> void:
	for c in [Color(0.98, 0.9, 0.74), Color(0.86, 0.62, 0.5), Color(0.78, 0.84, 0.88)]:
		var skin := Kit.painted("facade", c.darkened(0.02))
		skin.emission_enabled = true
		skin.emission_texture = Kit.tex("facade_lit")
		facades.append(skin)
	var made := 0
	for d in range(16, int(length), 34):
		var at := along(d)
		var out: Vector2 = at[0] + at[0].normalized() * 23.0
		if _road_gap(out) < 19.0 or maxf(absf(out.x), absf(out.y)) > LIMIT - 12:
			continue
		var p := Vector3(out.x, 0, out.y)
		var h := rng.randi_range(3, 7) * 3.6
		Kit.walls(self, Vector3(18, h, 18), p, facades[made % 3])
		Kit.box(self, Vector3(18.6, 0.35, 18.6), p + Vector3(0, h, 0), Kit.surface("concrete", Color(0.75, 0.72, 0.68), 3.0))
		_tank(p + Vector3(4, h + 0.2, 3))
		Kit.solid(self, Vector3(18, h, 18), p + Vector3(0, h / 2, 0))
		_blocked.append(Rect2(p.x - 10, p.z - 10, 20, 20))
		made += 1


func _mound(p: Vector3, wide: float, high: float) -> void:
	var dome := SphereMesh.new()
	dome.radius = wide
	dome.height = high
	dome.is_hemisphere = true
	dome.radial_segments = 22
	dome.rings = 8
	Kit.mesh(self, dome, p + Vector3(0, -0.4, 0), Kit.ground("grass", 9.0, Color(0.74, 0.72, 0.5), "dirt")).visibility_range_end = 0.0


func _gate() -> void:
	var at := along(16.0)
	var p := Vector3(at[0].x, 0, at[0].y)
	var yaw: float = atan2(-at[1].x, -at[1].y)
	var post := Node3D.new()
	post.position = p
	post.rotation.y = yaw
	add_child(post)
	var paint := Kit.surface("plaster", [Color(0.9, 0.45, 0.12), Color(0.2, 0.5, 0.35), Color(0.65, 0.15, 0.2), Color(0.2, 0.4, 0.65)][index % 4], 3.0)
	var half := road_width / 2.0 + 1.3
	for s in [-1, 1]:
		Kit.box(post, Vector3(1.0, 6.4, 1.0), Vector3(s * half, 3.2, 0), paint)
		Kit.ball(post, 0.6, Vector3(s * half, 6.8, 0), Kit.mat(Color(0.95, 0.8, 0.3), 0.3, 0.7))
		Kit.solid(post, Vector3(1.0, 6, 1.0), Vector3(s * half, 3, 0))
	Kit.box(post, Vector3(half * 2 + 1, 1.9, 0.4), Vector3(0, 5.7, 0), paint)
	for turn in [0.0, PI]:
		var z := 0.24 if turn == 0.0 else -0.24
		Kit.text(post, "%s जिला में स्वागत है" % info.hindi, Vector3(0, 6.05, z), 78, Color.WHITE, turn)
		Kit.text(post, "WELCOME TO %s" % info.name.to_upper(), Vector3(0, 5.25, z), 56, Color(1, 0.95, 0.6), turn)
	Kit.merge(post)
	_blocked.append(Rect2(p.x - 9, p.z - 9, 18, 18))


func _obstacles() -> void:
	var drum := Kit.mat(Color(0.75, 0.3, 0.05), 0.5)
	var white := Kit.mat(Color(0.85, 0.85, 0.82), 0.6)
	var side := 1.0
	for d in range(62, int(length) - 25, 58 if info.game == "fragile" else 85):
		var at := along(d)
		var p: Vector2 = at[0] + Vector2(-at[1].y, at[1].x) * 2.5 * side
		side = -side
		var q := Vector3(p.x, 0, p.y)
		Kit.cyl(self, 0.38, 0.38, 1.1, q + Vector3(0, 0.55, 0), drum)
		Kit.cyl(self, 0.39, 0.39, 0.25, q + Vector3(0, 0.7, 0), white)
		Kit.solid(self, Vector3(0.75, 1.4, 0.75), q + Vector3(0, 0.7, 0))


func _trees() -> void:
	var want: int = {"forest": 130, "city": 24, "tea": 36, "hills": 60}.get(info.scenery, 75)
	for k in want * 3:
		var p := Vector2(rng.randf_range(-LIMIT, LIMIT), rng.randf_range(-LIMIT, LIMIT))
		# Inside the loop stays mostly open; it is the playing field.
		var inside := p.length() < 72.0
		if (inside and info.game not in ["collect", "bull"]) or (p.length() < 26.0) or (inside and rng.randf() < 0.75):
			continue
		if p.distance_to(Vector2(field(42).x, field(42).z)) < 7.0 or _road_gap(p) < 9.0 or not _is_clear(p):
			continue
		_tree_spots.append(Vector3(p.x, 0, p.y))
		if _tree_spots.size() >= want:
			break
	_plant()


func _grass() -> void:
	var phone := OS.has_feature("mobile") or OS.has_feature("web")
	for x in range(-120, 120, 30):
		for z in range(-120, 120, 30):
			var middle := Vector2(x + 15, z + 15)
			var near := PackedVector2Array()
			for q in path:
				if q.distance_to(middle) < 30.0:
					near.append(q)
			var spots: Array[Transform3D] = []
			for k in 130 if phone else 300:
				var at := Vector2(x + rng.randf() * 30, z + rng.randf() * 30)
				if at.length() > 18.0 and _in_open(at) and _far_from(at, near):
					spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * PI).scaled(Vector3(0.6, rng.randf_range(0.14, 0.4), 0.6)), Vector3(at.x, 0, at.y)))
			if not spots.is_empty():
				Kit.scatter(self, Kit.cards("tuft"), Kit.foliage("tuft", Color(1.5, 1.42, 1.15), 0.05), spots, 45.0 if phone else 70.0).add_to_group("grass")


func _far_from(at: Vector2, points: PackedVector2Array) -> bool:
	for q in points:
		if q.distance_to(at) < road_width / 2.0 + 2.5:
			return false
	return true


func _in_open(at: Vector2) -> bool:
	for b in _blocked:
		if b.has_point(at):
			return false
	return true


func near_tree(at: Vector3) -> bool:
	for t in _tree_spots:
		if Vector2(t.x - at.x, t.z - at.z).length() < 2.2:
			return true
	return false


func is_free(at: Vector3) -> bool:
	return _is_clear(Vector2(at.x, at.z)) and Vector2(at.x, at.z).length() > 21.0


# --- Landmarks, all in the middle and at most about 18 m wide each way ------

func _claim(half: float) -> void:
	_blocked.append(Rect2(-half, -half, half * 2, half * 2))


func _mark_temple() -> void:
	var before := get_child_count()
	_temple(Vector3.ZERO)
	for k in range(before, get_child_count()):  # turn the door towards the playing field
		var part: Node3D = get_child(k)
		part.transform = Transform3D(Basis(Vector3.UP, PI)) * part.transform


func _mark_golghar() -> void:
	_claim(19)
	_golghar(Vector3.ZERO)


func _mark_orchard() -> void:
	_claim(4)
	_stall(Vector3.ZERO, info.place, Color(0.25, 0.5, 0.25))
	for k in 14:
		var a := k * TAU / 14.0
		_tree_spots.append(Vector3(cos(a), 0, sin(a)) * (13.0 if k % 2 else 18.0))


func _mark_pillar() -> void:
	_claim(6)
	var stone := Kit.surface("concrete", Color(0.95, 0.85, 0.68), 2.5)
	Kit.box(self, Vector3(9, 0.5, 9), Vector3(0, 0.25, 0), Kit.surface("brick", Color(0.95, 0.8, 0.7), 2.0))
	Kit.tower(self, [[0.5, 0.6, 0.6, 0, 1], [10.0, 0.42, 0.42, 0, 1]], stone)
	Kit.tower(self, [[10.0, 0.45, 0.45, 0, 1], [10.3, 0.8, 0.8, 0, 1], [10.9, 0.55, 0.55, 0, 1], [11.1, 0.85, 0.85, 0, 1], [11.3, 0.85, 0.85, 0, 1]], stone)
	Kit.hull(self, [[-0.75, 0.25, 11.6, 12.5, 0.8], [-0.4, 0.38, 11.5, 12.9, 0.8], [0.0, 0.32, 11.3, 12.3, 0.8], [0.8, 0.28, 11.3, 11.9, 0.8]], stone)  # sitting lion
	Kit.solid(self, Vector3(2, 10, 2), Vector3(0, 5, 0))


func _mark_stupa() -> void:
	_claim(18)
	var brick := Kit.surface("brick", Color(0.92, 0.72, 0.6), 2.2)
	for k in 5:
		Kit.cyl(self, 16.5 - k * 2.7, 17 - k * 2.7, 2.0, Vector3(0, 1.0 + k * 2.0, 0), brick)
	Kit.cyl(self, 3.0, 4.6, 3.5, Vector3(0, 11.7, 0), brick)
	Kit.solid(self, Vector3(26, 10, 26), Vector3(0, 5, 0))


func _mark_bodhi() -> void:
	_claim(12)
	var stone := Kit.surface("concrete", Color(0.86, 0.78, 0.64), 2.5)
	Kit.box(self, Vector3(18, 4, 18), Vector3(0, 2, 0), stone)
	Kit.tower(self, [[4, 5.2, 5.2, 0, 0.05], [20, 1.9, 1.9, 0, 0.05], [21, 1.5, 1.5, 0, 0.3]], stone)
	for k in 7:  # carved bands on the tall spire
		var w := lerpf(10.6, 4.6, k / 6.0)
		Kit.box(self, Vector3(w, 0.3, w), Vector3(0, 5.5 + k * 2.1, 0), Kit.surface("concrete", Color(0.7, 0.62, 0.5), 2.0))
	for x in [-7, 7]:
		for z in [-7, 7]:
			Kit.tower(self, [[4, 1.5, 1.5, 0, 0.05], [9, 0.5, 0.5, 0, 0.1]], stone, Vector3(x, 0, z))
	Kit.tower(self, [[21, 1.7, 1.7, 0, 1], [21.8, 1.7, 1.7, 0, 1], [24, 0.15, 0.15, 0, 1]], Kit.mat(Color(0.9, 0.72, 0.25), 0.3, 0.7))
	Kit.solid(self, Vector3(18, 16, 18), Vector3(0, 8, 0))


func _mark_ruins() -> void:
	_claim(18)
	var brick := Kit.surface("brick", Color(0.95, 0.72, 0.58), 1.8)
	for x in range(-15, 16, 6):  # rows of old brick cells
		for z in [-13, 13]:
			Kit.box(self, Vector3(0.9, 1.0 + rng.randf() * 1.6, 7), Vector3(x, 0.9, z), brick)
	for z in [-16.5, 16.5]:
		Kit.box(self, Vector3(31, 2.2, 0.9), Vector3(0, 1.1, z), brick)
		Kit.solid(self, Vector3(31, 4, 8), Vector3(0, 2, signf(z) * 13))
	for k in 4:
		Kit.box(self, Vector3(12 - k * 2.6, 2.2, 12 - k * 2.6), Vector3(0, 1.1 + k * 2.2, 0), brick)
	for k in 9:
		Kit.box(self, Vector3(3, 0.5, 0.7), Vector3(0, 0.25 + k * 0.5, 9.8 - k * 0.65), brick)
	Kit.solid(self, Vector3(12, 8, 12), Vector3(0, 4, 0))


func _mark_tomb() -> void:
	_claim(20)
	var stone := Kit.surface("concrete", Color(0.88, 0.74, 0.58), 3.0)
	Kit.cyl(self, 19, 19, 0.12, Vector3(0, 0.07, 0), _water())
	Kit.box(self, Vector3(19, 2.2, 19), Vector3(0, 1.1, 0), stone)
	Kit.cyl(self, 7.5, 7.5, 5.5, Vector3(0, 4.9, 0), stone, Vector3(0, PI / 8, 0))
	Kit.cyl(self, 6, 6, 3, Vector3(0, 9, 0), stone)
	Kit.tower(self, [[10.4, 5.6, 5.6, 0, 1], [12.5, 5.2, 5.2, 0, 1], [14.6, 3.6, 3.6, 0, 1], [16, 1.2, 1.2, 0, 1], [17.4, 0.12, 0.12, 0, 1]], stone)
	for k in 8:
		var a := k * TAU / 8
		Kit.ball(self, 1.0, Vector3(cos(a) * 7, 8.2, sin(a) * 7), stone)
		Kit.box(self, Vector3(1.8, 3.2, 1.8), Vector3(cos(a) * 6.7, 3.9, sin(a) * 6.7), Kit.mat(Color(0.14, 0.1, 0.08)), Vector3(0, -a, 0))
	for x in [-9, 9]:
		for z in [-9, 9]:
			Kit.cyl(self, 1.2, 1.2, 2.5, Vector3(x, 3.4, z), stone)
			Kit.ball(self, 1.3, Vector3(x, 4.8, z), stone)
	Kit.solid(self, Vector3(27, 10, 27), Vector3(0, 5, 0))


func _mark_fort() -> void:
	_claim(18)
	var red := Kit.surface("brick", Color(0.95, 0.62, 0.52), 2.2)
	for s in [-1, 1]:
		Kit.box(self, Vector3(30, 7, 1.6), Vector3(0, 3.5, s * 15), red)
		Kit.box(self, Vector3(1.6, 7, 30), Vector3(s * 15, 3.5, 0), red)
		for k in 11:  # battlements
			Kit.box(self, Vector3(1.4, 1.0, 1.7), Vector3(-14 + k * 2.8, 7.5, s * 15), red)
			Kit.box(self, Vector3(1.7, 1.0, 1.4), Vector3(s * 15, 7.5, -14 + k * 2.8), red)
		for z in [-15, 15]:
			Kit.cyl(self, 2.6, 3.0, 10, Vector3(s * 15, 5, z), red)
			Kit.ball(self, 2.5, Vector3(s * 15, 10, z), Kit.surface("plaster", Color(0.95, 0.88, 0.72), 3.0))
		for x in [-3.6, 3.6]:
			Kit.box(self, Vector3(3, 11, 3), Vector3(x, 5.5, s * 15.4), red)
		Kit.box(self, Vector3(4.4, 5.2, 2.2), Vector3(0, 2.6, s * 15.3), Kit.mat(Color(0.2, 0.12, 0.07), 0.7))
	Kit.solid(self, Vector3(33, 10, 33), Vector3(0, 5, 0))


func _mark_palace() -> void:
	_claim(18)
	var cream := Kit.surface("plaster", Color(0.96, 0.86, 0.68), 3.0)
	var red := Kit.surface("plaster", Color(0.7, 0.28, 0.2), 3.0)
	Kit.box(self, Vector3(30, 8, 14), Vector3(0, 4, 0), cream)
	Kit.box(self, Vector3(31, 0.5, 15), Vector3(0, 8.1, 0), red)
	Kit.box(self, Vector3(9, 11, 16), Vector3(0, 5.5, 0), cream)
	Kit.tower(self, [[11, 3.4, 3.4, 0, 1], [13, 3.2, 3.2, 0, 1], [14.8, 1.8, 1.8, 0, 1], [16, 0.12, 0.12, 0, 1]], red)
	for s in [-1, 1]:
		for k in 6:
			var x := (5.6 + k % 3 * 3.6) * (1 if k < 3 else -1)
			Kit.box(self, Vector3(1.6, 2.2, 0.2), Vector3(x, 2.4, s * 7.05), Kit.mat(Color(0.1, 0.2, 0.24), 0.3))
			Kit.box(self, Vector3(1.6, 1.8, 0.2), Vector3(x, 6, s * 7.05), Kit.mat(Color(0.1, 0.2, 0.24), 0.3))
		for x in [-3.6, -1.6, 1.6, 3.6]:
			Kit.cyl(self, 0.35, 0.4, 7, Vector3(x, 3.5, s * 9.2), cream)
		Kit.box(self, Vector3(9.4, 0.8, 2.6), Vector3(0, 7.3, s * 8.9), red)
	Kit.solid(self, Vector3(30, 10, 18), Vector3(0, 5, 0))


func _mark_factory() -> void:
	_claim(20)
	var steel := Kit.mat(Color(0.62, 0.64, 0.66), 0.4, 0.6)
	var cement := Kit.surface("concrete", Color(0.85, 0.82, 0.78), 3.0)
	for p in [Vector3(-11, 0, -8), Vector3(0, 0, -10), Vector3(11, 0, -8)]:
		Kit.cyl(self, 4.6, 4.6, 7, p + Vector3(0, 3.5, 0), steel)
		Kit.cyl(self, 0.5, 4.6, 1.2, p + Vector3(0, 7.6, 0), steel)
	for x in [-8, 8]:
		Kit.cyl(self, 0.9, 1.6, 19, Vector3(x, 9.5, 8), cement)
		for y in [13, 16]:
			Kit.cyl(self, 1.3, 1.4, 1.1, Vector3(x, y, 8), Kit.mat(Color(0.7, 0.1, 0.08)))
	Kit.box(self, Vector3(13, 6, 9), Vector3(0, 3, 9), cement)
	for y in [2.0, 3.2, 4.4]:
		Kit.cyl(self, 0.25, 0.25, 26, Vector3(0, y, 0), steel, Vector3(0, 0, PI / 2))
	Kit.solid(self, Vector3(32, 10, 28), Vector3(0, 5, 0))


func _mark_barrage() -> void:
	_claim(20)
	var cement := Kit.surface("concrete", Color(0.86, 0.84, 0.8), 3.0)
	_flat(Vector2.ZERO, Vector2(17, 38), 0.07, _water())
	for k in 6:
		var x := -17.5 + k * 7.0
		Kit.box(self, Vector3(1.4, 9, 8), Vector3(x, 4.5, 0), cement)
		if k < 5:
			Kit.box(self, Vector3(5.6, 3.6, 0.4), Vector3(x + 3.5, 3.4, 0), Kit.mat(Color(0.12, 0.3, 0.45), 0.5, 0.4))
	Kit.box(self, Vector3(38, 0.8, 6), Vector3(0, 7.4, 0), cement)
	for s in [-1, 1]:
		Kit.box(self, Vector3(38, 0.9, 0.2), Vector3(0, 8.2, s * 2.9), cement)
	Kit.solid(self, Vector3(38, 9, 9), Vector3(0, 4.5, 0))


func _mark_hill() -> void:
	_claim(20)
	_mound(Vector3.ZERO, 19, 13)
	var white := Kit.surface("plaster", Color(0.98, 0.93, 0.86), 3.0)
	Kit.box(self, Vector3(5, 3.2, 5), Vector3(0, 13.6, 0), white)
	Kit.tower(self, [[15.2, 2.3, 2.3, 0, 0.3], [17.5, 1.7, 1.7, 0, 0.4], [19.2, 0.4, 0.4, 0, 0.8]], Kit.surface("plaster", Color(0.9, 0.42, 0.1), 3.0))
	Kit.box(self, Vector3(1.2, 2, 0.1), Vector3(0, 13.2, 2.52), Kit.mat(Color(0.3, 0.14, 0.08)))
	for k in 16:  # steps up the slope
		var a := k / 16.0 * PI / 2
		Kit.box(self, Vector3(2.6, 0.7, 1.7), Vector3(0, sin(a) * 13.0 - 0.45, cos(a) * 19.0 + 0.3), white)
	for k in 10:
		var a := rng.randf() * TAU
		Kit.ball(self, rng.randf_range(0.8, 1.8), Vector3(cos(a) * 19, 0.4, sin(a) * 19), Kit.surface("concrete", Color(0.62, 0.57, 0.5), 3.0))
	Kit.solid(self, Vector3(28, 12, 28), Vector3(0, 6, 0))


func _rocks(high: float) -> Material:
	var rock := Kit.surface("concrete", Color(0.6, 0.52, 0.44), 4.0)
	for k in 26:
		var a := PI + rng.randf() * PI
		var r := rng.randf_range(5, 14)
		var s := rng.randf_range(3.0, 5.0)
		Kit.box(self, Vector3(s * 1.5, high * rng.randf_range(0.6, 1.1), s * 1.4), Vector3(cos(a) * r, high * 0.4, sin(a) * r * 0.7 - 2), rock, Vector3(rng.randf_range(-0.1, 0.1), rng.randf() * TAU, rng.randf_range(-0.1, 0.1)))
	Kit.solid(self, Vector3(30, high, 14), Vector3(0, high / 2, -7))
	return rock


func _mark_waterfall() -> void:
	_claim(18)
	var rock := _rocks(13.0)
	Kit.box(self, Vector3(9, 12.6, 5), Vector3(0, 6.3, -3), rock)
	var fall := PlaneMesh.new()
	fall.size = Vector2(4.5, 12.4)
	Kit.mesh(self, fall, Vector3(0, 6.3, -0.42), Kit.mat(Color(0.8, 0.9, 0.96, 0.85), 0.2, 0.0, 0.15), Vector3(PI / 2, 0, 0))
	Kit.cyl(self, 9, 9, 0.12, Vector3(0, 0.07, 7), _water())
	for k in 9:
		Kit.ball(self, rng.randf_range(0.3, 0.7), Vector3(rng.randf_range(-2.4, 2.4), 0.2, rng.randf_range(-0.2, 1.2)), Kit.mat(Color(0.92, 0.96, 1.0, 0.7)))


func _mark_cave() -> void:
	_claim(18)
	var rock := _rocks(8.0)
	Kit.box(self, Vector3(15, 6.5, 7), Vector3(0, 3.2, -2), rock)
	Kit.box(self, Vector3(3.4, 4.2, 0.3), Vector3(0, 2.1, 1.5), Kit.surface("concrete", Color(0.8, 0.72, 0.6), 1.5))
	Kit.box(self, Vector3(1.9, 3.2, 0.4), Vector3(0, 1.6, 1.55), Kit.mat(Color(0.02, 0.02, 0.02)))


func _mark_mela() -> void:
	_claim(18)
	var steel := Kit.mat(Color(0.75, 0.1, 0.12), 0.4, 0.4)
	for k in 12:  # big wheel
		var a := k * TAU / 12
		var hub := Vector3(0, 9, 0)
		var rim := hub + Vector3(cos(a), sin(a), 0) * 7.5
		for z in [-0.8, 0.8]:
			Kit.box(self, Vector3(7.5, 0.12, 0.12), hub.lerp(rim, 0.5) + Vector3(0, 0, z), steel, Vector3(0, 0, a))
			Kit.box(self, Vector3(3.95, 0.16, 0.16), hub + Vector3(cos(a + PI / 12), sin(a + PI / 12), 0) * 7.25 + Vector3(0, 0, z), steel, Vector3(0, 0, a + PI / 12 + PI / 2))
		Kit.box(self, Vector3(1.3, 0.9, 1.3), rim + Vector3(0, -0.7, 0), Kit.mat(Color.from_hsv(k / 12.0, 0.75, 0.6)))
	for s in [-1, 1]:
		for z in [-1.4, 1.4]:
			Kit.box(self, Vector3(0.3, 9.8, 0.3), Vector3(s * 2.0, 4.5, z), steel, Vector3(0, 0, s * 0.42))
	Kit.solid(self, Vector3(12, 8, 4), Vector3(0, 4, 0))
	for p in [Vector3(-12, 0, -11), Vector3(12, 0, -11), Vector3(-12, 0, 11), Vector3(12, 0, 11)]:
		var cloth := Kit.mat(Color.from_hsv(rng.randf(), 0.7, 0.62))
		Kit.cyl(self, 3.4, 3.4, 2.6, p + Vector3(0, 1.3, 0), Kit.mat(Color(0.88, 0.84, 0.74)))
		Kit.cyl(self, 0.1, 4.0, 2.4, p + Vector3(0, 3.8, 0), cloth)
		Kit.solid(self, Vector3(6, 4, 6), p + Vector3(0, 2, 0))


func _mark_train() -> void:
	_claim(20)
	var steel := Kit.mat(Color(0.35, 0.33, 0.32), 0.4, 0.7)
	for z in [-0.85, 0.85]:
		Kit.box(self, Vector3(38, 0.16, 0.12), Vector3(0, 0.3, z), steel)
	for k in 27:
		Kit.box(self, Vector3(0.35, 0.18, 2.8), Vector3(-18.2 + k * 1.4, 0.12, 0), Kit.surface("concrete", Color(0.7, 0.68, 0.64), 2.0))
	for k in 3:
		var x := -12.0 + k * 12.0
		var paint := Models.paint(Color(0.6, 0.08, 0.05) if k == 0 else Color(0.06, 0.2, 0.45))
		Kit.box(self, Vector3(11.4, 3.0, 2.9), Vector3(x, 2.5, 0), paint)
		Kit.box(self, Vector3(11.2, 0.3, 2.6), Vector3(x, 4.1, 0), Kit.mat(Color(0.6, 0.6, 0.6), 0.5, 0.4))
		for w in 6:
			for s in [-1, 1]:
				Kit.box(self, Vector3(1.0, 0.9, 0.06), Vector3(x - 4.4 + w * 1.75, 3.0, s * 1.46), Kit.mat(Color(0.04, 0.05, 0.07), 0.2))
		for wx in [-4, -2.6, 2.6, 4]:
			for z in [-0.85, 0.85]:
				Kit.cyl(self, 0.45, 0.45, 0.14, Vector3(x + wx, 0.8, z), steel, Vector3(PI / 2, 0, 0))
	Kit.box(self, Vector3(36, 0.9, 5), Vector3(0, 0.45, -5.5), Kit.surface("concrete", Color(0.85, 0.8, 0.74), 3.0))
	for x in [-14, -5, 5, 14]:
		Kit.cyl(self, 0.12, 0.12, 4, Vector3(x, 2.9, -5.5), steel)
	Kit.box(self, Vector3(34, 0.15, 6), Vector3(0, 4.9, -5.5), Kit.mat(Color(0.5, 0.2, 0.12), 0.6))
	Kit.solid(self, Vector3(38, 5, 12), Vector3(0, 2.5, -2.5))
