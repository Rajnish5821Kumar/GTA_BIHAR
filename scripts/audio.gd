extends Node
## Autoload: volume settings, character speech with lip movement, and one-shot sounds.
## Only one person speaks at a time. Story lines interrupt passing comments.

const VoiceData = preload("res://scripts/voice_data.gd")
const BUSES := ["Voice", "Vehicle", "Music", "Ambience"]
const DEFAULTS := {"Master": 1.0, "Voice": 1.0, "Vehicle": 0.7, "Music": 0.3, "Ambience": 0.7}

var volumes := DEFAULTS.duplicate()
var line := ""  # the voice line being spoken now
var speaker: Node3D = null
var story := false
var _near: AudioStreamPlayer3D
var _flat: AudioStreamPlayer
var _music: AudioStreamPlayer
var _started := 0.0  # seconds of the current line played so far
var _length := 0.0
var _duck := 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	for bus in BUSES:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var limiter := AudioEffectHardLimiter.new()  # stops loud moments from distorting
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, limiter)
	_near = AudioStreamPlayer3D.new()
	_near.bus = "Voice"
	_near.unit_size = 9.0
	_near.max_db = 0.0
	_near.max_distance = 70.0
	add_child(_near)
	_flat = AudioStreamPlayer.new()
	_flat.bus = "Voice"
	add_child(_flat)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	_music.stream = sfx("music", true)
	_music.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music)
	var config := ConfigFile.new()
	config.load("user://settings.cfg")
	for bus in volumes:
		volumes[bus] = clampf(float(config.get_value("sound", bus, DEFAULTS[bus])), 0.0, 1.0)
	_apply()
	_music.play()


func set_volume(bus: String, value: float, remember := true) -> void:
	volumes[bus] = clampf(value, 0.0, 1.0)
	_apply()
	if remember:
		var config := ConfigFile.new()
		config.load("user://settings.cfg")
		config.set_value("sound", bus, volumes[bus])
		config.save("user://settings.cfg")


## Music and surroundings get quieter while someone speaks.
func _apply() -> void:
	for bus in volumes:
		var level: float = volumes[bus] * (_duck if bus in ["Music", "Ambience", "Vehicle"] else 1.0)
		var index := AudioServer.get_bus_index(bus)
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(level, 0.0001)))
		AudioServer.set_bus_mute(index, volumes[bus] <= 0.001)


func sfx(title: String, looped := false) -> AudioStreamWAV:
	var wav: AudioStreamWAV = load("res://audio/sfx/%s.wav" % title)
	if looped and wav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
	return wav


func voice(title: String) -> AudioStreamWAV:
	return load("res://audio/voice/%s.wav" % title)


func is_speaking() -> bool:
	return line != ""


## Returns the length in seconds, or 0 if the line was not played.
func speak(title: String, from: Node3D = null, is_story := true) -> float:
	if is_speaking() and not is_story:
		return 0.0
	hush()
	var stream := voice(title)
	line = title
	speaker = from
	story = is_story
	_started = 0.0
	_length = stream.get_length()
	if from:
		_near.global_position = from.global_position + Vector3(0, 1.6, 0)
		_near.unit_size = 9.0 if is_story else 22.0  # shouts carry further
		_near.stream = stream
		_near.play()
	else:
		_flat.stream = stream
		_flat.play()
	return _length


func hush() -> void:
	_near.stop()
	_flat.stop()
	if is_instance_valid(speaker) and speaker.has_method("move_mouth"):
		speaker.move_mouth(0.0)
	speaker = null
	line = ""


func _process(delta: float) -> void:
	var want := 0.45 if is_speaking() else 1.0
	if not is_equal_approx(_duck, want):
		_duck = move_toward(_duck, want, delta * 2.5)
		_apply()
	if not is_speaking():
		return
	_started += delta
	if _started >= _length:
		hush()
	elif is_instance_valid(speaker):
		_near.global_position = speaker.global_position + Vector3(0, 1.6, 0)
		if speaker.has_method("move_mouth"):
			var shape: String = VoiceData.MOUTH[line]
			speaker.move_mouth(int(shape[mini(int(_started * 20.0), shape.length() - 1)]) / 9.0)


## Runs a looping sound only while the listener can hear it; saves work on phones.
func keep_loop(p: AudioStreamPlayer3D, listener: Vector3) -> void:
	var gap := p.global_position.distance_to(listener)
	if p.playing:
		if gap > p.max_distance + 8.0:
			p.stop()
	elif gap < p.max_distance:
		p.play(randf() * p.stream.get_length())


var _ui: AudioStreamPlayer


func click() -> void:
	_ui_sound("click", -6.0)


func ding() -> void:
	_ui_sound("gate", -4.0)


func _ui_sound(title: String, db: float) -> void:
	if _ui == null:
		_ui = AudioStreamPlayer.new()
		_ui.process_mode = Node.PROCESS_MODE_ALWAYS
		_ui.max_polyphony = 3
		add_child(_ui)
	_ui.stream = sfx(title)
	_ui.volume_db = db
	_ui.play()


## Makes a 3D sound player attached to something in the world.
func emitter(parent: Node3D, stream: AudioStream, bus: String, reach: float, db := 0.0, size := 6.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.bus = bus
	p.max_distance = reach
	p.unit_size = size
	p.volume_db = db
	p.max_polyphony = 1
	parent.add_child(p)
	return p
