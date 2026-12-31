extends CharacterBody3D
## Arcade vehicle used for both the motorcycle and the SUV. Forward is -Z.

const Kit = preload("res://scripts/kit.gd")
const Models = preload("res://scripts/models.gd")
const Shop = preload("res://scripts/shop.gd")
const SPECS := {
	"bike": {
		"title": "Raftaar 150", "open": true, "width": 0.8, "length": 2.1, "height": 1.1,
		"top": 27.0, "accel": 8.0, "brake": 16.0, "wheelbase": 1.4, "grip": 9.0,
		"seat": Vector3(0, 0.08, 0.25), "burn": 0.010,
	},
	"suv": {
		"title": "Bihari Bison 4x4", "open": false, "width": 1.95, "length": 4.6, "height": 1.8,
		"top": 38.0, "accel": 7.0, "brake": 18.0, "wheelbase": 2.8, "grip": 7.0,
		"seat": Vector3(-0.4, 0.3, 0.1), "burn": 0.016,
	},
}

var kind := "bike"
var spec: Dictionary
var driver: Node3D = null
var fuel := 100.0
var damage := 0.0
var cargo: Node3D
var _steer := 0.0
var _visual: Node3D
var _wheels: Array[Node3D] = []
var _front: Array[Node3D] = []
var _lamps: Array[SpotLight3D] = []
var _brake_mat: StandardMaterial3D
var gear := 0
var _starter: AudioStreamPlayer3D
var _idle: AudioStreamPlayer3D
var _run: AudioStreamPlayer3D
var _road: AudioStreamPlayer3D
var _squeal: AudioStreamPlayer3D
var _shift: AudioStreamPlayer3D
var _surface := ""
var _since_start := 0.0
var _shift_dip := 0.0
var _horn: AudioStreamPlayer3D
var _last_speed := 0.0
var _paint := StandardMaterial3D.new()  # this vehicle only, so it can be repainted


func _ready() -> void:
	_paint.roughness = 0.28
	_paint.metallic = 0.4
	apply_garage()
	add_to_group("vehicles")
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(spec.width, spec.height - 0.15, spec.length)
	col.shape = shape
	col.position.y = spec.height / 2.0 + 0.075
	add_child(col)
	_visual = Node3D.new()
	_visual.position.y = 0.075  # tyres rest on the road surface
	add_child(_visual)
	_brake_mat = StandardMaterial3D.new()
	_brake_mat.albedo_color = Color(0.6, 0.05, 0.05)
	_brake_mat.emission = Color(1, 0.1, 0.05)
	if kind == "bike":
		_build_bike()
	else:
		_build_suv()
	Kit.merge(_visual)
	for w in _wheels:
		Kit.merge(w)
	_build_sounds()


## Paint and upgrades bought in the garage.
func apply_garage() -> void:
	var g: Dictionary = Game.garage[kind]
	spec = SPECS[kind].duplicate()
	spec.accel *= 1.0 + 0.13 * int(g.engine)
	spec.top *= 1.0 + 0.06 * int(g.engine)
	spec.brake *= 1.0 + 0.16 * int(g.brake)
	spec.burn *= 1.0 - 0.2 * int(g.tank)
	_paint.albedo_color = Shop.PAINTS[int(g.paint)][1] if int(g.paint) >= 0 else Color(0.5, 0.52, 0.54)


func speed() -> float:
	return velocity.dot(-global_basis.z)


func seat_transform() -> Transform3D:
	return _visual.global_transform * Transform3D(Basis(), spec.seat)


func park_at(pos: Vector3, yaw: float) -> void:
	global_transform = Transform3D(Basis(Vector3.UP, yaw), pos)
	velocity = Vector3.ZERO
	reset_physics_interpolation()


func toggle_lights() -> void:
	for l in _lamps:
		l.visible = not l.visible


func _physics_process(delta: float) -> void:
	var throttle := 0.0
	var turn := 0.0
	var handbrake := driver == null
	if driver:
		throttle = Input.get_axis("back", "forward")
		turn = Input.get_axis("right", "left")
		handbrake = Input.is_action_pressed("jump")
	var fwd_speed := speed()
	var ratio := clampf(absf(fwd_speed) / spec.top, 0.0, 1.0)
	_steer = lerpf(_steer, turn * lerpf(0.6, 0.07, sqrt(ratio)), 1.0 - exp(-7.0 * delta))
	rotate_y(fwd_speed * tan(_steer) / spec.wheelbase * delta)

	var forward := -global_basis.z
	var right := global_basis.x
	fwd_speed = velocity.dot(forward)
	var side_speed := velocity.dot(right)
	var braking := handbrake or (throttle * fwd_speed < 0.0 and absf(fwd_speed) > 0.5)
	if braking:
		fwd_speed = move_toward(fwd_speed, 0.0, spec.brake * (0.6 if handbrake else 1.0) * delta)
	elif throttle != 0.0:
		var power: float = spec.accel * (1.0 - damage * 0.005) * (0.2 if fuel <= 0.0 else 1.0)
		if throttle > 0.0:
			fwd_speed += throttle * power * maxf(0.0, 1.0 - fwd_speed / spec.top) * 1.6 * delta
		else:
			fwd_speed = maxf(fwd_speed + throttle * power * delta, -7.0)
	else:
		fwd_speed = move_toward(fwd_speed, 0.0, (1.0 + absf(fwd_speed) * 0.08) * delta)
	side_speed *= exp(-(1.8 if handbrake and driver else spec.grip * (1.0 - 0.45 * Game.wet)) * delta)
	fuel = maxf(0.0, fuel - absf(fwd_speed) * delta * spec.burn)

	var vertical := velocity.y - 14.0 * delta
	velocity = forward * fwd_speed + right * side_speed
	velocity.y = vertical if not is_on_floor() else -0.5
	var before := Vector2(velocity.x, velocity.z).length()
	if driver:
		Game.bump("km", before * delta / 1000.0)
		Game.best("top_speed", before * 3.6)
	move_and_slide()
	var lost := before - Vector2(velocity.x, velocity.z).length()
	if lost > 4.0:
		_crash(lost)
	_animate(fwd_speed, braking and driver != null, delta)


func _crash(force: float) -> void:
	damage = minf(100.0, damage + force * 1.5)
	if driver:
		Game.hurt(maxf(0.0, force - 6.0) * (2.0 if spec.open else 1.0))


func _animate(fwd_speed: float, braking: bool, delta: float) -> void:
	var accel := (fwd_speed - _last_speed) / delta
	_last_speed = fwd_speed
	var lateral := clampf(fwd_speed * fwd_speed * tan(_steer) / spec.wheelbase, -12.0, 12.0)
	var lean := lateral * 0.045 if spec.open else -lateral * 0.007
	if spec.open and driver == null:
		lean = 0.18  # side stand
	var smooth := 1.0 - exp(-8.0 * delta)
	_visual.rotation.z = lerpf(_visual.rotation.z, lean, smooth)
	_visual.rotation.x = lerpf(_visual.rotation.x, clampf(accel * 0.004, -0.06, 0.06), smooth)
	for w in _wheels:
		w.rotate_x(-fwd_speed * delta / 0.36)
	for f in _front:
		f.rotation.y = _steer
	_brake_mat.emission_enabled = braking
	_update_sounds(fwd_speed, braking, delta)


# --- Sound -----------------------------------------------------------------

func _build_sounds() -> void:
	var bike: bool = spec.open
	_starter = Audio.emitter(self, Audio.sfx("bike_start"), "Vehicle", 60.0, 2.0)
	_idle = Audio.emitter(self, Audio.sfx("bike_idle" if bike else "truck_idle", true), "Vehicle", 60.0)
	_run = Audio.emitter(self, Audio.sfx("bike_run" if bike else "car_run", true), "Vehicle", 90.0)
	_road = Audio.emitter(self, Audio.sfx("road_dirt", true), "Vehicle", 40.0)
	_squeal = Audio.emitter(self, Audio.sfx("brake", true), "Vehicle", 60.0)
	_shift = Audio.emitter(self, Audio.sfx("gear"), "Vehicle", 30.0, -2.0)
	_horn = Audio.emitter(self, Audio.sfx("horn_bike" if bike else "carhorn_1", true), "Vehicle", 120.0, 0.0, 9.0)


func is_on_dirt() -> bool:
	var p := global_position
	return p.x < 90.0 or (p.x < 632.0 and absf(p.z) > 6.0)


func _update_sounds(fwd_speed: float, braking: bool, delta: float) -> void:
	if driver == null:
		if _idle.playing:
			for p: AudioStreamPlayer3D in [_starter, _idle, _run, _road, _squeal, _horn]:
				p.stop()
			gear = 0
		return
	var pace := absf(fwd_speed)
	if not _idle.playing:  # just got on: kick start, then idle
		_starter.play()
		_since_start = 0.0
		for p: AudioStreamPlayer3D in [_idle, _run, _road, _squeal]:
			p.volume_db = -60.0
			p.play()
		_road.stream_paused = false
	_since_start += delta
	# Five gears; the engine note climbs in each gear and drops at every change.
	var step: float = spec.top / 5.2
	var wanted := clampi(int(pace / step) + 1, 1, 5)
	if wanted > gear or pace < (gear - 1) * step - 1.5:
		if gear > 0 and wanted != gear:
			_shift.play()
			_shift_dip = 1.0
		gear = wanted
	_shift_dip = move_toward(_shift_dip, 0.0, delta * 5.0)
	var revs := clampf((pace - (gear - 1) * step) / step, 0.0, 1.0)
	if gear > 1:
		revs = 0.35 + revs * 0.65
	var load_on := Input.get_action_strength("forward")
	var warm := clampf((_since_start - 0.9) * 2.5, 0.0, 1.0)
	var smooth := 1.0 - exp(-9.0 * delta)
	_run.pitch_scale = lerpf(_run.pitch_scale, 0.62 + revs * 0.75 + gear * 0.03, smooth)
	_idle.pitch_scale = lerpf(_idle.pitch_scale, 1.0 + revs * 0.6, smooth)
	var drive := clampf(pace / 5.0, 0.0, 1.0)
	_fade(_run, warm * maxf(drive, load_on * 0.6) * (0.55 + 0.35 * load_on) * (1.0 - _shift_dip * 0.7), smooth)
	_fade(_idle, warm * (1.0 - drive * 0.8) * 0.8, smooth)
	var surface := "road_dirt" if is_on_dirt() else "road_tar"
	if surface != _surface:
		_surface = surface
		_road.stream = Audio.sfx(surface, true)
		_road.play()
	_road.pitch_scale = 0.8 + clampf(pace / spec.top, 0.0, 1.0) * 0.5
	_fade(_road, clampf(pace / 14.0, 0.0, 1.0) * 0.55, smooth)
	_fade(_squeal, 0.6 * clampf((pace - 5.0) / 10.0, 0.0, 1.0) if braking else 0.0, 1.0 - exp(-20.0 * delta))
	if Input.is_action_pressed("horn"):
		if not _horn.playing:
			_horn.play()
	elif _horn.playing:
		_horn.stop()


func _fade(p: AudioStreamPlayer3D, level: float, smooth: float) -> void:
	p.volume_db = linear_to_db(maxf(0.0005, lerpf(db_to_linear(p.volume_db), level, smooth)))


# --- Models ----------------------------------------------------------------

func _wheel(pos: Vector3, radius: float, width: float, steers: bool) -> void:
	var pivot := Node3D.new()
	pivot.position = pos
	_visual.add_child(pivot)
	if steers:
		_front.append(pivot)
	var spin := Node3D.new()
	pivot.add_child(spin)
	Models.wheel(spin, Vector3.ZERO, radius, width, spec.open)
	_wheels.append(spin)


func _lamp(pos: Vector3) -> void:
	Kit.ball(_visual, 0.1, pos, Kit.mat(Color(1, 0.96, 0.8), 0.2, 0.0, 0.6))
	var l := SpotLight3D.new()
	l.position = pos + Vector3(0, 0, -0.15)
	l.rotation.x = -0.08
	l.spot_range = 45.0
	l.spot_angle = 32.0
	l.light_energy = 6.0
	l.visible = false
	_visual.add_child(l)
	_lamps.append(l)


func _build_bike() -> void:
	var paint := _paint
	var dark := Kit.mat(Color(0.06, 0.06, 0.065), 0.65)
	var steel := Kit.mat(Color(0.7, 0.7, 0.72), 0.2, 0.85)
	_wheel(Vector3(0, 0.34, -0.72), 0.34, 0.1, true)
	_wheel(Vector3(0, 0.34, 0.7), 0.34, 0.12, false)
	# Tank, seat, side panels, tail and mudguards.
	Kit.hull(_visual, [[-0.46, 0.06, 0.82, 0.9, 0.9], [-0.36, 0.14, 0.76, 1.0, 0.8], [-0.15, 0.17, 0.75, 1.02, 0.8], [0.08, 0.11, 0.76, 0.9, 0.7], [0.14, 0.07, 0.77, 0.86, 0.7]], paint)
	Kit.hull(_visual, [[0.04, 0.09, 0.77, 0.87, 0.7], [0.3, 0.14, 0.77, 0.87, 0.7], [0.75, 0.13, 0.8, 0.92, 0.7], [0.9, 0.08, 0.83, 0.91, 0.8]], dark)
	Kit.hull(_visual, [[0.12, 0.1, 0.55, 0.78, 0.5], [0.4, 0.12, 0.58, 0.8, 0.5], [0.98, 0.05, 0.76, 0.85, 0.7]], paint)
	Kit.hull(_visual, [[-0.98, 0.06, 0.62, 0.66, 0.6], [-0.72, 0.07, 0.7, 0.735, 0.6], [-0.45, 0.06, 0.62, 0.66, 0.6]], paint)
	Kit.hull(_visual, [[0.45, 0.07, 0.68, 0.72, 0.6], [0.72, 0.08, 0.7, 0.735, 0.6], [1.05, 0.07, 0.52, 0.57, 0.6]], dark)
	# Engine with cooling fins, frame tubes, exhaust.
	Kit.hull(_visual, [[-0.22, 0.09, 0.26, 0.45, 0.5], [0.18, 0.13, 0.26, 0.48, 0.5]], steel)
	for k in 6:
		Kit.box(_visual, Vector3(0.2, 0.018, 0.2), Vector3(0, 0.49 + k * 0.038, -0.08), steel, Vector3(-0.2, 0, 0))
	Kit.cyl(_visual, 0.022, 0.022, 0.68, Vector3(0, 0.55, -0.32), dark, Vector3(-0.45, 0, 0))
	for x in [-0.09, 0.09]:
		Kit.cyl(_visual, 0.022, 0.026, 0.82, Vector3(x, 0.68, -0.6), steel, Vector3(0.32, 0, 0))
		Kit.cyl(_visual, 0.018, 0.018, 0.62, Vector3(x, 0.36, 0.42), dark, Vector3(PI / 2 - 0.05, 0, 0))
		Kit.cyl(_visual, 0.03, 0.03, 0.36, Vector3(x * 1.3, 0.58, 0.6), steel, Vector3(0.3, 0, 0))
	Kit.cyl(_visual, 0.045, 0.055, 0.7, Vector3(0.17, 0.36, 0.62), steel, Vector3(PI / 2 + 0.12, 0, 0))
	Kit.cyl(_visual, 0.022, 0.022, 0.5, Vector3(0.12, 0.3, 0.05), steel, Vector3(PI / 2, 0, 0))
	# Handlebar, mirrors, instruments.
	Kit.cyl(_visual, 0.014, 0.014, 0.7, Vector3(0, 1.08, -0.42), dark, Vector3(0, 0, PI / 2))
	Kit.cyl(_visual, 0.05, 0.05, 0.05, Vector3(0, 1.06, -0.5), dark, Vector3(0.6, 0, 0))
	for x in [-0.32, 0.32]:
		Kit.cyl(_visual, 0.02, 0.02, 0.13, Vector3(x, 1.08, -0.42), dark, Vector3(0, 0, PI / 2))
		Kit.cyl(_visual, 0.006, 0.006, 0.2, Vector3(x * 0.8, 1.17, -0.44), dark, Vector3(0, 0, -x))
		Kit.ball(_visual, 0.05, Vector3(x * 0.92, 1.27, -0.44), dark)
	Kit.box(_visual, Vector3(0.12, 0.07, 0.05), Vector3(0, 0.82, 1.0), _brake_mat)
	Kit.box(_visual, Vector3(0.2, 0.12, 0.015), Vector3(0, 0.66, 1.06), Kit.mat(Color(0.93, 0.93, 0.88)))
	_lamp(Vector3(0, 0.95, -0.66))
	cargo = Node3D.new()
	_visual.add_child(cargo)
	for x in [-0.32, 0.32]:
		Kit.tower(cargo, [[0.36, 0.15, 0.15, 0, 1], [0.7, 0.16, 0.16, 0, 1], [0.82, 0.09, 0.09, 0, 1], [0.9, 0.1, 0.1, 0, 1]], steel, Vector3(x, 0, 0.7))
	cargo.visible = false


func _build_suv() -> void:
	Models.car(_visual, 4.5, 1.86, 1.86, _paint, _brake_mat, true)
	var dark := Kit.mat(Color(0.07, 0.07, 0.075), 0.7)
	for x in [-0.62, 0.62]:  # roof rails
		Kit.cyl(_visual, 0.025, 0.025, 1.9, Vector3(x, 1.92, 0.75), dark, Vector3(PI / 2, 0, 0))
	Kit.text(_visual, "BR 01 GB 0001", Vector3(0, 0.54, 2.385), 7, Color.BLACK).outline_size = 0
	for x in [-0.84, 0.84]:
		_wheel(Vector3(x, 0.38, -1.4), 0.38, 0.25, true)
		_wheel(Vector3(x, 0.38, 1.4), 0.38, 0.25, false)
	_lamp(Vector3(-0.65, 0.92, -2.2))
	_lamp(Vector3(0.65, 0.92, -2.2))
