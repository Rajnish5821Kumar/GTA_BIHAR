extends Node3D
## Rain showers: falling drops around the camera, sound, a grey sky and slippery roads.

const Kit = preload("res://scripts/kit.gd")

var main: Node3D
var wet := 0.0  # 0 dry, 1 pouring
var raining := false
var _change_in := 200.0
var _drops: GPUParticles3D
var _sound: AudioStreamPlayer
var _thunder: AudioStreamPlayer
var _thunder_in := 8.0


func _ready() -> void:
	_change_in = randf_range(150, 280)
	_drops = GPUParticles3D.new()
	_drops.amount = 260 if OS.has_feature("mobile") or OS.has_feature("web") else 650
	_drops.lifetime = 0.75
	_drops.visibility_aabb = AABB(Vector3(-20, -16, -20), Vector3(40, 32, 40))
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drops.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var how := ParticleProcessMaterial.new()
	how.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	how.emission_box_extents = Vector3(12, 1, 12)
	how.direction = Vector3(0.08, -1, 0)
	how.spread = 1.0
	how.initial_velocity_min = 15.0
	how.initial_velocity_max = 19.0
	how.gravity = Vector3.ZERO
	_drops.process_material = how
	var drop := BoxMesh.new()
	drop.size = Vector3(0.012, 0.5, 0.012)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_color = Color(0.78, 0.85, 0.95, 0.42)
	drop.material = look
	_drops.draw_pass_1 = drop
	_drops.emitting = false
	_drops.visible = false
	add_child(_drops)
	_sound = _player("rain", true)
	_thunder = _player("thunder", false)


func _player(title: String, looped: bool) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = Audio.sfx(title, looped)
	p.bus = "Ambience"
	add_child(p)
	return p


func start_rain(seconds := 80.0) -> void:
	raining = true
	_change_in = seconds
	_thunder_in = randf_range(3, 8)


func _process(delta: float) -> void:
	_change_in -= delta
	if _change_in <= 0.0:
		if raining:
			raining = false
			_change_in = randf_range(220, 420)
		else:
			start_rain(randf_range(55, 100))
	var falling: bool = raining and not main.levels.active
	wet = move_toward(wet, 1.0 if falling else 0.0, delta * (0.25 if falling else 0.12))
	if main.levels.active:
		wet = 0.0
	Game.wet = wet
	_drops.visible = wet > 0.05
	_drops.emitting = falling and wet > 0.2
	if _drops.visible:
		_drops.global_position = main.rig.camera.global_position + Vector3(0, 7, 0)
	if wet > 0.02:
		if not _sound.playing:
			_sound.play()
		_sound.volume_db = linear_to_db(wet * 0.7)
	elif _sound.playing:
		_sound.stop()
	if falling:
		_thunder_in -= delta
		if _thunder_in <= 0.0:
			_thunder_in = randf_range(14, 30)
			_thunder.play()
