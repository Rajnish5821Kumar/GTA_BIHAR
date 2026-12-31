extends Node3D
## Third-person orbit camera with an optional first-person view.

var player: CharacterBody3D
var yaw := 0.0
var pitch := -0.2
var first_person := false
var camera: Camera3D
var _arm: SpringArm3D
var _idle := 10.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # keeps the view right behind the menu
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_arm = SpringArm3D.new()
	var probe := SphereShape3D.new()
	probe.radius = 0.2
	_arm.shape = probe
	_arm.add_excluded_object(player.get_rid())
	for v in get_tree().get_nodes_in_group("vehicles"):
		_arm.add_excluded_object(v.get_rid())
	add_child(_arm)
	camera = Camera3D.new()
	camera.near = 0.12
	camera.far = 900.0
	camera.fov = 68.0
	_arm.add_child(camera)
	camera.make_current()


func look(motion: Vector2) -> void:
	motion *= Game.look_speed
	yaw = wrapf(yaw - motion.x, -PI, PI)
	pitch = clampf(pitch - motion.y, -1.2, 0.5)
	_idle = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.relative * 0.0028)
	elif event.is_action_pressed("camera"):
		first_person = not first_person


func _process(delta: float) -> void:
	var pad := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if pad.length() > 0.2:
		look(pad * 2.4 * delta)
	_idle += delta
	var v: CharacterBody3D = player.vehicle
	var at := player.get_global_transform_interpolated().origin
	var distance := 4.2
	var height := 1.65
	if v:
		at = v.get_global_transform_interpolated().origin
		distance = 5.2 if v.spec.open else 7.5
		height = 1.6 if v.spec.open else 2.1
		if _idle > 1.0 and absf(v.speed()) > 1.0:
			yaw = lerp_angle(yaw, v.rotation.y, 1.0 - exp(-3.0 * delta))
			pitch = lerpf(pitch, -0.16, 1.0 - exp(-2.0 * delta))
		camera.fov = lerpf(camera.fov, 68.0 + clampf(v.speed(), 0, 38) * 0.4, 0.05)
	else:
		camera.fov = lerpf(camera.fov, 68.0, 0.1)
	if first_person:
		distance = 0.0
		height = 1.7
		if v:
			at += v.global_basis * Vector3(0 if v.spec.open else -0.4, 0, -0.35)
			height = 1.75 if v.spec.open else 1.6
	player.body.visible = not first_person and (v == null or v.spec.open)
	global_position = at + Vector3(0, height, 0)
	rotation = Vector3(pitch, yaw, 0)
	_arm.spring_length = distance
	player.camera_yaw = yaw
