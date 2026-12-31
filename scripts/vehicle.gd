extends CharacterBody3D
## Arcade vehicle used for both the motorcycle and the SUV. Forward is -Z.

const Kit = preload("res://scripts/kit.gd")
const SPECS := {
	"bike": {
		"title": "Raftaar 150", "open": true, "width": 0.8, "length": 2.1, "height": 1.1,
		"top": 27.0, "accel": 8.0, "brake": 16.0, "wheelbase": 1.4, "grip": 9.0,
		"seat": Vector3(0, 0.08, 0.25), "burn": 0.010, "pitch": 1.3,
	},
	"suv": {
		"title": "Bihari Bison 4x4", "open": false, "width": 1.95, "length": 4.6, "height": 1.8,
		"top": 38.0, "accel": 7.0, "brake": 18.0, "wheelbase": 2.8, "grip": 7.0,
		"seat": Vector3(-0.4, 0.3, 0.1), "burn": 0.016, "pitch": 0.7,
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
var _engine: AudioStreamPlayer3D
var _horn: AudioStreamPlayer3D
var _last_speed := 0.0


func _ready() -> void:
	spec = SPECS[kind]
	add_to_group("vehicles")
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(spec.width, spec.height - 0.15, spec.length)
	col.shape = shape
	col.position.y = spec.height / 2.0 + 0.075
	add_child(col)
	_visual = Node3D.new()
	add_child(_visual)
	_brake_mat = StandardMaterial3D.new()
	_brake_mat.albedo_color = Color(0.6, 0.05, 0.05)
	_brake_mat.emission = Color(1, 0.1, 0.05)
	if kind == "bike":
		_build_bike()
	else:
		_build_suv()
	_engine = _sound(_tone(62.0, true), -14.0)
	_horn = _sound(_tone(410.0, false), -6.0)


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
	side_speed *= exp(-(1.8 if handbrake and driver else spec.grip) * delta)
	fuel = maxf(0.0, fuel - absf(fwd_speed) * delta * spec.burn)

	var vertical := velocity.y - 14.0 * delta
	velocity = forward * fwd_speed + right * side_speed
	velocity.y = vertical if not is_on_floor() else -0.5
	var before := Vector2(velocity.x, velocity.z).length()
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
	if driver and not _engine.playing:
		_engine.play()
	elif not driver and _engine.playing:
		_engine.stop()
	_engine.pitch_scale = spec.pitch * (0.8 + absf(fwd_speed) / spec.top * 1.8)
	if driver and Input.is_action_pressed("horn"):
		if not _horn.playing:
			_horn.play()
	elif _horn.playing:
		_horn.stop()


# --- Sound -----------------------------------------------------------------

func _sound(stream: AudioStream, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = db
	p.unit_size = 8.0
	p.max_distance = 80.0
	add_child(p)
	return p


## One second of looping tone made in code, so there are no audio files to license.
func _tone(hz: float, rough: bool) -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	data.resize(rate * 2)
	for i in rate:
		var t := float(i) / rate
		var v := fposmod(t * hz, 1.0) * 2.0 - 1.0
		if rough:
			v = v * 0.5 + sin(t * TAU * hz * 0.5) * 0.4
		else:
			v = signf(v) * 0.3 + signf(sin(t * TAU * 520.0)) * 0.3
		data.encode_s16(i * 2, int(clampf(v, -1, 1) * 15000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = rate
	return wav


# --- Models ----------------------------------------------------------------

func _wheel(pos: Vector3, radius: float, width: float, steers: bool) -> void:
	var pivot := Node3D.new()
	pivot.position = pos
	_visual.add_child(pivot)
	if steers:
		_front.append(pivot)
	var spin := Node3D.new()
	pivot.add_child(spin)
	var flat := Vector3(0, 0, PI / 2)
	Kit.cyl(spin, radius, radius, width, Vector3.ZERO, Kit.mat(Color(0.07, 0.07, 0.07)), flat)
	Kit.cyl(spin, radius * 0.6, radius * 0.6, width + 0.02, Vector3.ZERO, Kit.mat(Color(0.7, 0.7, 0.72), 0.3, 0.8), flat)
	Kit.box(spin, Vector3(width + 0.04, radius * 1.1, 0.06), Vector3.ZERO, Kit.mat(Color(0.2, 0.2, 0.22)))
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
	var paint := Kit.mat(Color(0.7, 0.08, 0.08), 0.25, 0.3)
	var dark := Kit.mat(Color(0.12, 0.12, 0.13), 0.6)
	var steel := Kit.mat(Color(0.7, 0.7, 0.72), 0.25, 0.8)
	_wheel(Vector3(0, 0.34, -0.72), 0.34, 0.12, true)
	_wheel(Vector3(0, 0.34, 0.7), 0.34, 0.14, false)
	Kit.box(_visual, Vector3(0.28, 0.35, 0.5), Vector3(0, 0.45, -0.02), steel)
	Kit.box(_visual, Vector3(0.3, 0.26, 0.6), Vector3(0, 0.84, -0.2), paint)
	Kit.box(_visual, Vector3(0.28, 0.12, 0.85), Vector3(0, 0.82, 0.45), dark)
	Kit.box(_visual, Vector3(0.18, 0.06, 0.6), Vector3(0, 0.72, 0.72), paint)
	Kit.box(_visual, Vector3(0.16, 0.06, 0.5), Vector3(0, 0.71, -0.72), paint)
	for x in [-0.1, 0.1]:
		Kit.cyl(_visual, 0.025, 0.025, 0.8, Vector3(x, 0.68, -0.62), steel, Vector3(0.3, 0, 0))
	Kit.cyl(_visual, 0.02, 0.02, 0.75, Vector3(0, 1.08, -0.45), dark, Vector3(0, 0, PI / 2))
	Kit.cyl(_visual, 0.05, 0.06, 0.8, Vector3(0.2, 0.36, 0.5), steel, Vector3(PI / 2, 0, 0))
	Kit.box(_visual, Vector3(0.14, 0.08, 0.05), Vector3(0, 0.78, 1.04), _brake_mat)
	_lamp(Vector3(0, 0.95, -0.66))
	cargo = Node3D.new()
	_visual.add_child(cargo)
	for x in [-0.32, 0.32]:
		Kit.cyl(cargo, 0.12, 0.17, 0.5, Vector3(x, 0.65, 0.72), steel)
	cargo.visible = false


func _build_suv() -> void:
	var paint := Kit.mat(Color(0.93, 0.93, 0.92), 0.25, 0.3)
	var glass := Kit.mat(Color(0.08, 0.11, 0.14), 0.1, 0.4)
	var dark := Kit.mat(Color(0.12, 0.12, 0.13), 0.6)
	Kit.box(_visual, Vector3(1.85, 0.65, 4.4), Vector3(0, 0.82, 0), paint)
	Kit.box(_visual, Vector3(1.7, 0.62, 2.75), Vector3(0, 1.45, 0.6), glass)
	Kit.box(_visual, Vector3(1.72, 0.1, 2.7), Vector3(0, 1.8, 0.62), paint)
	for x in [-0.84, 0.84]:
		for z in [-0.72, 0.45, 1.9]:
			Kit.box(_visual, Vector3(0.08, 0.64, 0.12), Vector3(x, 1.45, z), paint)
		Kit.box(_visual, Vector3(0.05, 0.06, 2.4), Vector3(x * 0.9, 1.9, 0.62), dark)
		Kit.box(_visual, Vector3(0.25, 0.14, 0.12), Vector3(x * 1.25, 1.25, -0.6), dark)
		Kit.box(_visual, Vector3(0.2, 0.4, 0.06), Vector3(x * 0.95, 0.95, 2.21), _brake_mat)
		Kit.box(_visual, Vector3(0.2, 0.1, 2.0), Vector3(x * 1.1, 0.42, 0), dark)
	Kit.box(_visual, Vector3(1.0, 0.35, 0.06), Vector3(0, 0.88, -2.21), dark)
	for k in 5:
		Kit.box(_visual, Vector3(0.05, 0.3, 0.04), Vector3(-0.36 + k * 0.18, 0.88, -2.25), Kit.mat(Color(0.8, 0.8, 0.82), 0.2, 0.8))
	Kit.box(_visual, Vector3(1.9, 0.22, 0.25), Vector3(0, 0.5, -2.25), dark)
	Kit.box(_visual, Vector3(1.9, 0.22, 0.25), Vector3(0, 0.5, 2.22), dark)
	Kit.box(_visual, Vector3(0.6, 0.15, 0.03), Vector3(0, 0.62, 2.36), Kit.mat(Color(0.95, 0.95, 0.9)))
	Kit.text(_visual, "BR 01 GB 0001", Vector3(0, 0.62, 2.39), 8, Color.BLACK).outline_size = 0
	for x in [-0.82, 0.82]:
		_wheel(Vector3(x, 0.38, -1.4), 0.38, 0.26, true)
		_wheel(Vector3(x, 0.38, 1.4), 0.38, 0.26, false)
	_lamp(Vector3(-0.7, 0.92, -2.2))
	_lamp(Vector3(0.7, 0.92, -2.2))
