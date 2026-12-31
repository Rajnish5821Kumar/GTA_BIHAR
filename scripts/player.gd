extends CharacterBody3D
## On-foot movement plus entering and leaving vehicles.

const Human = preload("res://scripts/human.gd")
const Shop = preload("res://scripts/shop.gd")
const WALK := 3.2
const RUN := 7.0
const JUMP := 5.2
const GRAVITY := 14.0
const REACH := 3.6

var vehicle: CharacterBody3D = null
var camera_yaw := 0.0  # written by the camera rig
var body: Node3D
var _shape: CollisionShape3D
var _tired := false


func _ready() -> void:
	_shape = CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.8
	_shape.shape = capsule
	_shape.position.y = 0.9
	add_child(_shape)
	body = Human.new()
	body.own_cloth = StandardMaterial3D.new()
	body.own_cloth.roughness = 0.95
	add_child(body)
	wear()


func _physics_process(delta: float) -> void:
	if vehicle:
		global_transform = vehicle.seat_transform()
		Game.stamina = minf(100.0, Game.stamina + 12.0 * delta)
		return
	var stick := Input.get_vector("left", "right", "forward", "back")
	var dir := Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, camera_yaw)
	if Game.stamina <= 0.0:
		_tired = true
	elif Game.stamina > 25.0:
		_tired = false
	var running := Input.is_action_pressed("sprint") and not _tired and stick.length() > 0.1
	Game.stamina = clampf(Game.stamina + (-14.0 if running else 12.0) * delta, 0.0, 100.0)
	var goal := dir * (RUN if running else WALK)
	var grip := 12.0 if is_on_floor() else 3.0
	velocity.x = lerpf(velocity.x, goal.x, 1.0 - exp(-grip * delta))
	velocity.z = lerpf(velocity.z, goal.z, 1.0 - exp(-grip * delta))
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP
	move_and_slide()
	if dir.length() > 0.1:
		body.rotation.y = lerp_angle(body.rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-12.0 * delta))
	body.animate(Vector2(velocity.x, velocity.z).length(), is_on_floor(), delta)


func wear() -> void:
	body.dress(Shop.CLOTHES[int(Game.outfit.color)][1], int(Game.outfit.chashma) == 2, int(Game.outfit.pagdi) == 2)


func nearest_vehicle() -> CharacterBody3D:
	var best: CharacterBody3D = null
	var best_d := REACH
	for v in get_tree().get_nodes_in_group("vehicles"):
		var d: float = global_position.distance_to(v.global_position)
		if d < best_d:
			best_d = d
			best = v
	return best


func toggle_vehicle() -> void:
	if vehicle:
		_leave()
		return
	var v := nearest_vehicle()
	if v:
		vehicle = v
		v.driver = self
		_shape.disabled = true
		velocity = Vector3.ZERO
		body.rotation = Vector3.ZERO
		body.sit()
		body.visible = v.spec.open


func _leave() -> void:
	if vehicle.velocity.length() > 5.0:
		Game.say("पहले गाड़ी धीरे करो!  (Slow down first)", 2.0, "slow_down")
		return
	var v := vehicle
	var spot := exit_spot(v)
	v.driver = null
	vehicle = null
	global_transform = Transform3D(Basis(), spot)
	body.rotation = Vector3(0, v.rotation.y, 0)
	body.visible = true
	_shape.disabled = false
	reset_physics_interpolation()


## First free place around the vehicle, so the player never lands inside a wall.
func exit_spot(v: CharacterBody3D) -> Vector3:
	var side: float = v.spec.width / 2.0 + 0.7
	var end: float = v.spec.length / 2.0 + 0.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _shape.shape
	query.exclude = [v.get_rid(), get_rid()]
	for offset in [Vector3(-side, 0, 0), Vector3(side, 0, 0), Vector3(0, 0, end), Vector3(0, 0, -end)]:
		var spot: Vector3 = v.global_transform * offset + Vector3(0, 0.1, 0)
		query.transform = Transform3D(Basis(), spot + Vector3(0, 0.92, 0))
		if get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			return spot
	return v.global_position + Vector3(0, 2.2, 0)
