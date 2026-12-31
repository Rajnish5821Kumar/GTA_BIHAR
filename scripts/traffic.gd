extends Node3D
## AI traffic. Vehicles follow closed loops on the left side of the road,
## slow for corners and stop for anything in front of them.

const Kit = preload("res://scripts/kit.gd")
const Models = preload("res://scripts/models.gd")
const TYPES := {
	"auto": {"length": 2.8, "width": 1.4, "height": 1.8, "top": 9.0},
	"car": {"length": 4.0, "width": 1.7, "height": 1.5, "top": 13.0},
	"bus": {"length": 9.0, "width": 2.4, "height": 3.0, "top": 10.0},
	"truck": {"length": 7.0, "width": 2.3, "height": 2.8, "top": 10.0},
}

var player: CharacterBody3D
var active := true
var cars: Array[Dictionary] = []
var _tick := 0


func _ready() -> void:
	# Highway and main road: out along the north lane, back along the south lane.
	_fill(_loop([Vector2(110, 3), Vector2(110, -3), Vector2(1040, -3), Vector2(1040, 3)], 2.8),
		["bus", "car", "auto", "truck", "car", "auto", "car", "bus", "auto", "car"])
	_fill(_block(640, 820, -180, -90), ["auto", "car", "car"])
	_fill(_block(820, 1000, 90, 180), ["car", "auto", "bus"])
	_fill(_block(640, 820, 90, 180), ["auto", "car"])


## Loop around city blocks, keeping the blocks on the driver's left.
func _block(x0: float, x1: float, z0: float, z1: float) -> PackedVector2Array:
	var o := 2.6
	return _loop([Vector2(x0 + o, z1 - o), Vector2(x1 - o, z1 - o), Vector2(x1 - o, z0 + o), Vector2(x0 + o, z0 + o)], 5.0)


## Turns corner points into a closed path with rounded corners.
func _loop(corners: Array, radius: float) -> PackedVector2Array:
	var path := PackedVector2Array()
	for i in corners.size():
		var c: Vector2 = corners[i]
		var a: Vector2 = c + (corners[i - 1] - c).normalized() * radius
		var b: Vector2 = c + (corners[(i + 1) % corners.size()] - c).normalized() * radius
		for k in 7:
			var t := k / 6.0
			path.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
	return path


func _fill(path: PackedVector2Array, kinds: Array) -> void:
	var total := 0.0
	for i in path.size():
		total += path[i].distance_to(path[(i + 1) % path.size()])
	for n in kinds.size():
		var left := total * n / kinds.size()
		var i := 0
		while true:
			var step := path[i].distance_to(path[(i + 1) % path.size()])
			if left <= step:
				break
			left -= step
			i = (i + 1) % path.size()
		var next := (i + 1) % path.size()
		var dir := (path[next] - path[i]).normalized()
		_spawn(kinds[n], path, next, path[i] + dir * left, dir, n)


func _spawn(kind: String, path: PackedVector2Array, next: int, at: Vector2, dir: Vector2, n: int) -> void:
	var spec: Dictionary = TYPES[kind]
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(spec.width, spec.height - 0.3, spec.length)
	col.shape = shape
	col.position.y = spec.height / 2.0 + 0.15
	body.add_child(col)
	body.position = Vector3(at.x, 0.12, at.y)
	body.rotation.y = atan2(-dir.x, -dir.y)
	add_child(body)
	_model(body, kind, n)
	Kit.merge(body)
	var engine := Audio.emitter(body, Audio.sfx({"auto": "auto_run", "car": "car_run", "bus": "diesel_run", "truck": "diesel_run"}[kind], true), "Vehicle", 50.0, -5.0, 5.0)
	var horn := Audio.emitter(body, Audio.sfx({"auto": "horn_auto", "car": "carhorn_1", "bus": "horn_bus", "truck": "horn_truck"}[kind]), "Vehicle", 110.0, 0.0, 9.0)
	cars.append({"engine": engine, "horn": horn, "honk": randf_range(1.0, 2.5), "body": body, "spec": spec, "path": path, "next": next, "speed": 0.0, "blocked": false, "wait": 0.0, "ghost": 0.0})


func _physics_process(delta: float) -> void:
	if not active:
		return
	_tick += 1
	for n in cars.size():
		var car := cars[n]
		if (_tick + n) % 4 == 0:
			_look_ahead(car, n, delta * 4.0)
		_drive(car, delta)


func _look_ahead(car: Dictionary, n: int, delta: float) -> void:
	car.ghost = maxf(0.0, car.ghost - delta)
	var by_traffic := false
	var by_player := false
	for m in cars.size():
		if m != n and _in_front(car, cars[m].body.global_position, cars[m].spec.length / 2.0):
			by_traffic = true
			break
	for v in get_tree().get_nodes_in_group("vehicles"):
		by_player = by_player or _in_front(car, v.global_position, v.spec.length / 2.0)
	if player and player.vehicle == null:
		by_player = by_player or _in_front(car, player.global_position, 0.5)
	# Two AI vehicles waiting for each other would never move, so one is let through.
	car.wait = car.wait + delta if by_traffic and car.speed < 0.5 else 0.0
	if car.wait > 5.0:
		car.ghost = 3.0
		car.wait = 0.0
	if by_player and car.speed < 1.0:  # waiting for the player: honk now and then
		car.honk -= delta
		if car.honk <= 0.0:
			car.honk = randf_range(3.5, 7.0)
			car.horn.play()
	Audio.keep_loop(car.engine, player.global_position)
	car.engine.pitch_scale = 0.7 + car.speed / car.spec.top * 0.5
	car.blocked = by_player or (by_traffic and car.ghost <= 0.0)


func _in_front(car: Dictionary, at: Vector3, half: float) -> bool:
	var body: Node3D = car.body
	var to := at - body.global_position
	var ahead := to.dot(-body.global_basis.z)
	var gap: float = ahead - car.spec.length / 2.0 - half
	return ahead > 0.0 and gap < 2.5 + car.speed * 0.9 and absf(to.dot(body.global_basis.x)) < 1.9


func _drive(car: Dictionary, delta: float) -> void:
	var body: Node3D = car.body
	var at := Vector2(body.position.x, body.position.z)
	var path: PackedVector2Array = car.path
	var goal := path[car.next]
	var after := path[(car.next + 1) % path.size()]
	var dir := (goal - at).normalized()
	var want: float = car.spec.top
	if at.distance_to(goal) < 16.0 and goal.distance_to(after) < 4.0:
		want = 4.5  # corner
	if car.blocked:
		want = 0.0
	car.speed = move_toward(car.speed, want, (11.0 if want < car.speed else 3.0) * delta)
	var left: float = car.speed * delta
	while left > 0.0:
		var step := at.distance_to(path[car.next])
		if step > left:
			at = at.move_toward(path[car.next], left)
			break
		at = path[car.next]
		left -= step
		car.next = (car.next + 1) % path.size()
	body.position = Vector3(at.x, 0.12, at.y)
	if car.speed > 0.1 and dir.length() > 0.5:
		body.rotation.y = lerp_angle(body.rotation.y, atan2(-dir.x, -dir.y), 1.0 - exp(-7.0 * delta))


func _model(b: Node3D, kind: String, n: int) -> void:
	var s: Dictionary = TYPES[kind]
	var red := Kit.mat(Color(0.5, 0.03, 0.03), 0.2, 0.1, 0.4)
	var lamp := Kit.mat(Color(0.93, 0.95, 1.0), 0.05, 0.1, 0.4)
	var w: float = s.width
	var l: float = s.length
	match kind:
		"auto":
			Models.auto(b)
			Models.wheel(b, Vector3(0, 0.22, -1.1), 0.24, 0.12)
			for x in [-0.56, 0.56]:
				Models.wheel(b, Vector3(x, 0.22, 0.85), 0.24, 0.12)
				Kit.box(b, Vector3(0.14, 0.1, 0.04), Vector3(x * 0.85, 0.72, 1.4), red)
			return
		"car":
			Models.car(b, l, w, s.height, Models.paint([Color(0.45, 0.04, 0.04), Color(0.08, 0.16, 0.34), Color(0.55, 0.56, 0.58), Color(0.16, 0.17, 0.18)][n % 4]), red)
		"bus":
			Models.bus(b)
		"truck":
			Models.truck(b)
	var big := kind != "car"
	var r := 0.48 if big else 0.31
	for sx in [-1, 1]:
		for sz in [-0.31, 0.31]:
			if big:
				Models.arch(b, sx * w * 0.5, r, sz * l, r * 1.16)
			Models.wheel(b, Vector3(sx * (w / 2 - 0.1), r - 0.04, sz * l), r, 0.28 if big else 0.2)
		if big:
			Kit.ball(b, 0.12, Vector3(sx * w * 0.38, 0.95, -l / 2), lamp)
			Kit.box(b, Vector3(0.2, 0.18, 0.05), Vector3(sx * w * 0.4, 0.9, l / 2 + 0.02), red)
