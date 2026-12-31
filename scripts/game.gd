extends Node
## Autoload: shared player stats, signals and input bindings.

signal money_changed(amount: int)
signal message(text: String, seconds: float)
signal player_down

const VOICES := {
	"chacha_job": preload("res://audio/voice/chacha_job.wav"),
	"chacha_again": preload("res://audio/voice/chacha_again.wav"),
	"dairy_loaded": preload("res://audio/voice/dairy_loaded.wav"),
	"gupta_thanks": preload("res://audio/voice/gupta_thanks.wav"),
}

var voice: AudioStreamPlayer
var money := 150
var health := 100.0
var stamina := 100.0


func _ready() -> void:
	voice = AudioStreamPlayer.new()
	voice.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(voice)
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


func add_money(amount: int) -> void:
	money = maxi(0, money + amount)
	money_changed.emit(money)


## Shows a message. With a voice line, the text stays up until the speech ends.
func say(text: String, seconds := 4.0, line := "") -> void:
	if line != "":
		voice.stream = VOICES[line]
		voice.play()
		seconds = maxf(seconds, voice.stream.get_length() + 1.0)
	message.emit(text, seconds)


func hurt(amount: float) -> void:
	if health <= 0.0:
		return
	health = maxf(0.0, health - amount)
	if health == 0.0:
		player_down.emit()
