extends Control
## On-screen controls for phones: left stick, right-side look area, action buttons.

const STICK := 90.0

var rig: Node3D
var player: CharacterBody3D
var _stick_id := -1
var _look_id := -1
var _center := Vector2.ZERO
var _knob := Vector2.ZERO
var _buttons: Array[TouchScreenButton] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for b in [["JUMP\nBRAKE", "jump"], ["RUN", "sprint"], ["TALK\nBUY", "interact"], ["RIDE", "vehicle"], ["HORN", "horn"], ["VIEW", "camera"], ["LIGHT", "lights"], ["II", "pause"]]:
		_buttons.append(_button(b[0], b[1]))
	resized.connect(_layout)
	_layout()


func _button(title: String, action: String) -> TouchScreenButton:
	var tex := GradientTexture2D.new()
	tex.width = 92
	tex.height = 92
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.92, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0, 0.45), Color(0, 0, 0, 0.55), Color(0, 0, 0, 0)])
	tex.gradient = g
	var b := TouchScreenButton.new()
	b.texture_normal = tex
	b.action = action
	add_child(b)
	var l := Label.new()
	l.text = title
	l.size = Vector2(92, 92)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 16)
	b.add_child(l)
	return b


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
		if Rect2(b.position, Vector2(92, 92)).has_point(at):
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
	draw_circle(_center, STICK, Color(0, 0, 0, 0.3))
	draw_circle(_center + _knob, 38, Color(1, 1, 1, 0.45))
