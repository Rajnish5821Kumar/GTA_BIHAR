extends Control
## On-screen controls for phones: left stick, right-side look area, action buttons.

const UI = preload("res://scripts/ui.gd")
const STICK := 90.0

var rig: Node3D
var player: CharacterBody3D
var can_act := false
var _stick_id := -1
var _look_id := -1
var _center := Vector2.ZERO
var _knob := Vector2.ZERO
var _buttons: Array[TouchScreenButton] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for b in [["arrow_upward", "JUMP", "jump"], ["directions_run", "RUN", "sprint"], ["chat", "TALK", "interact"], ["two_wheeler", "RIDE", "vehicle"], ["campaign", "HORN", "horn"], ["visibility", "VIEW", "camera"], ["highlight", "LIGHT", "lights"], ["pause", "", "pause"]]:
		_buttons.append(_button(b[0], b[1], b[2]))
	resized.connect(_layout)
	_layout()


func _disc(color: Color) -> GradientTexture2D:
	var tex := GradientTexture2D.new()
	tex.width = 92
	tex.height = 92
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.88, 0.89, 0.96, 1.0])
	g.colors = PackedColorArray([color, color, Color(UI.CREAM, 0.75), Color(UI.CREAM, 0.75), Color(UI.CREAM, 0)])
	tex.gradient = g
	return tex


func _button(symbol: String, title: String, action: String) -> TouchScreenButton:
	var b := TouchScreenButton.new()
	b.texture_normal = _disc(Color(UI.INK, 0.62))
	b.texture_pressed = _disc(Color(UI.GOLD, 0.85))
	b.action = action
	add_child(b)
	var words := UI.label(b, UI.icon(symbol), 38)
	words.name = "Symbol"
	words.size = Vector2(92, 74 if title != "" else 92)
	var small := UI.label(b, title, 14, UI.CREAM, 700)
	small.name = "Title"
	small.position.y = 58
	small.size = Vector2(92, 22)
	for l in [words, small]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return b


func _show(n: int, on: bool, symbol := "", title := "") -> void:
	var b := _buttons[n]
	if b.visible != on:
		b.visible = on
	if title != "" and b.get_node("Title").text != title:
		b.get_node("Title").text = title
		b.get_node("Symbol").text = UI.icon(symbol)


## Only the buttons that do something right now are shown.
func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var v: CharacterBody3D = player.vehicle
	_show(0, true, "stop_circle" if v else "arrow_upward", "BRAKE" if v else "JUMP")
	_show(1, v == null)
	_show(2, can_act)
	_show(3, v != null or player.nearest_vehicle() != null, "exit_to_app" if v else "two_wheeler", "UTRO" if v else "RIDE")
	_show(4, v != null)
	_show(6, v != null)


func _layout() -> void:
	var s := size
	var spots := [Vector2(-120, -125), Vector2(-225, -110), Vector2(-120, -230), Vector2(-225, -215), Vector2(-330, -110), Vector2(-120, -335), Vector2(-225, -320)]
	for i in spots.size():
		_buttons[i].position = s + spots[i]
	_buttons[7].position = Vector2(s.x / 2 - 46, 6)
	_center = Vector2(170, s.y - 160)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < size.x * 0.4 and event.position.y > size.y * 0.4 and _stick_id < 0:
				_stick_id = event.index
				_move(event.position)
			elif event.position.x > size.x * 0.4 and _look_id < 0 and not _on_button(event.position):
				_look_id = event.index
		elif event.index == _stick_id:
			release()
		elif event.index == _look_id:
			_look_id = -1
	elif event is InputEventScreenDrag:
		if event.index == _stick_id:
			_move(event.position)
		elif event.index == _look_id:
			rig.look(event.relative * 0.005)


func _on_button(at: Vector2) -> bool:
	for b in _buttons:
		if b.visible and Rect2(b.position, Vector2(92, 92)).has_point(at):
			return true
	return false


func release() -> void:
	_stick_id = -1
	_look_id = -1
	_move(_center)


func _move(at: Vector2) -> void:
	_knob = (at - _center).limit_length(STICK)
	var v := _knob / STICK
	_axis("left", -v.x)
	_axis("right", v.x)
	_axis("forward", -v.y)
	_axis("back", v.y)
	queue_redraw()


func _axis(action: String, amount: float) -> void:
	if amount > 0.15:
		Input.action_press(action, amount)
	else:
		Input.action_release(action)


func _draw() -> void:
	draw_circle(_center, STICK, Color(UI.INK, 0.4))
	draw_arc(_center, STICK, 0, TAU, 48, Color(UI.CREAM, 0.6), 3, true)
	draw_circle(_center + _knob, 38, Color(UI.CREAM, 0.6))
