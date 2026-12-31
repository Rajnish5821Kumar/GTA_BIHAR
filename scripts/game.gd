extends Node
## Autoload: shared player stats, signals and input bindings.

signal money_changed(amount: int)
signal message(text: String, seconds: float)
signal player_down
signal save_wanted

var money := 150
var health := 100.0
var stamina := 100.0
var owned := {}  # business id -> level
var districts := {}  # district id -> stars won, 1 to 3
var quality := 2  # 0 low, 1 medium, 2 high
var save_path := "user://save.json"  # tests use their own file


func _ready() -> void:
	# Lets every label show Hindi (Devanagari) text on all devices.
	ThemeDB.get_default_theme().default_font.fallbacks = [load("res://fonts/NotoSansDevanagari.ttf"), load("res://fonts/Stars.ttf")]
	_bind("forward", [KEY_W, KEY_UP], JOY_AXIS_LEFT_Y, -1.0)
	_bind("back", [KEY_S, KEY_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	_bind("left", [KEY_A, KEY_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_bind("right", [KEY_D, KEY_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_bind("jump", [KEY_SPACE], -1, 0.0, JOY_BUTTON_A)
	_bind("sprint", [KEY_SHIFT], -1, 0.0, JOY_BUTTON_LEFT_SHOULDER)
	_bind("interact", [KEY_E], -1, 0.0, JOY_BUTTON_X)
	_bind("vehicle", [KEY_F], -1, 0.0, JOY_BUTTON_Y)
	_bind("camera", [KEY_V], -1, 0.0, JOY_BUTTON_RIGHT_STICK)
	_bind("lights", [KEY_L], -1, 0.0, JOY_BUTTON_DPAD_UP)
	_bind("horn", [KEY_H], -1, 0.0, JOY_BUTTON_LEFT_STICK)
	_bind("pause", [KEY_ESCAPE, KEY_P], -1, 0.0, JOY_BUTTON_START)


func _bind(action: String, keys: Array, axis := -1, axis_value := 0.0, button := -1) -> void:
	InputMap.add_action(action, 0.2)
	for key in keys:
		var k := InputEventKey.new()
		k.physical_keycode = key
		InputMap.action_add_event(action, k)
	if axis >= 0:
		var m := InputEventJoypadMotion.new()
		m.axis = axis as JoyAxis
		m.axis_value = axis_value
		InputMap.action_add_event(action, m)
	if button >= 0:
		var b := InputEventJoypadButton.new()
		b.button_index = button as JoyButton
		InputMap.action_add_event(action, b)


## Written to a second file first, so a crash while saving cannot damage the old save.
func write_save(data: Dictionary) -> bool:
	var temp := save_path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	return DirAccess.rename_absolute(temp, save_path) == OK


## Returns an empty dictionary when there is no usable save.
func read_save() -> Dictionary:
	if not FileAccess.file_exists(save_path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(save_path)) != OK or not json.data is Dictionary:
		return {}
	return json.data if json.data.get("version") == 1.0 else {}


func load_quality() -> void:
	var config := ConfigFile.new()
	var normal := 1 if OS.has_feature("mobile") or OS.has_feature("web") else 2
	config.load("user://settings.cfg")
	set_quality(int(config.get_value("graphics", "quality", normal)), false)


func set_quality(level: int, remember := true) -> void:
	quality = clampi(level, 0, 2)
	var view := get_viewport()
	view.scaling_3d_scale = [0.6, 0.8, 1.0][quality]
	view.msaa_3d = Viewport.MSAA_2X if quality == 2 else Viewport.MSAA_DISABLED
	RenderingServer.directional_shadow_atlas_set_size([1024, 1024, 2048][quality], true)
	for sun in get_tree().get_nodes_in_group("sun"):
		sun.shadow_enabled = quality > 0
	for patch in get_tree().get_nodes_in_group("grass"):
		patch.visible = quality > 0
	if remember:
		var config := ConfigFile.new()
		config.load("user://settings.cfg")
		config.set_value("graphics", "quality", quality)
		config.save("user://settings.cfg")


func add_money(amount: int) -> void:
	money = maxi(0, money + amount)
	money_changed.emit(money)


## Shows a message. A voice line starts together with its text and the text stays up
## until the speech ends. Passing comments (not story) never interrupt anyone.
func say(text: String, seconds := 4.0, line := "", from: Node3D = null, story := true) -> void:
	if line != "":
		var length := Audio.speak(line, from, story)
		if length == 0.0:
			return
		seconds = length + 0.6
	message.emit(text, seconds)


func hurt(amount: float) -> void:
	if health <= 0.0:
		return
	health = maxf(0.0, health - amount)
	if health == 0.0:
		player_down.emit()
