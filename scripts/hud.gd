extends CanvasLayer
## What is on screen while playing, and opening or closing the menu.

const UI = preload("res://scripts/ui.gd")
const Menu = preload("res://scripts/menu.gd")
const Minimap = preload("res://scripts/minimap.gd")
const Touch = preload("res://scripts/touch.gd")
const Gauge = preload("res://scripts/gauge.gd")

var main: Node3D
var world: Node3D
var player: CharacterBody3D
var rig: Node3D
var mission: Node3D
var business: Node3D
var levels: Node3D
var clock := ""
var started := false
var has_save := false
var menu: Control
var _play: Control
var _touch: Control
var _money: Label
var _shown_money := 0.0
var _time: Label
var _task: Label
var _away: Label
var _prompt_box: PanelContainer
var _prompt: Label
var _speech_box: PanelContainer
var _speech: Label
var _gauge: Control
var _health: ProgressBar
var _stamina: ProgressBar
var _danger: Panel
var _cross: Label
var _toast: PanelContainer
var _toasts: Array = []
var _toast_left := 0.0
var _speech_left := 0.0
var _had_mouse := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var touch := DisplayServer.is_touchscreen_available()
	_play = Control.new()
	_play.theme = UI.theme()
	_play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_play)
	_danger = Panel.new()
	var edge := UI.box(Color.TRANSPARENT, 0, 0, UI.RED, 46)
	edge.draw_center = false
	edge.border_blend = true
	_danger.add_theme_stylebox_override("panel", edge)
	_danger.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_danger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play.add_child(_danger)
	_build_corner()
	_build_money()
	_build_middle()
	_gauge = Gauge.new()
	_play.add_child(_gauge)
	if touch:  # the bottom corner belongs to the buttons
		_gauge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		_place_gauge(118)
	else:
		_gauge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		_place_gauge(-206)
	_touch = Touch.new()
	_touch.rig = rig
	_touch.player = player
	_play.add_child(_touch)
	_touch.visible = touch
	has_save = not Game.read_save().is_empty()
	if has_save:
		main.load_game()
	menu = Menu.new()
	menu.hud = self
	menu.main = main
	add_child(menu)
	_safe_area()
	get_viewport().size_changed.connect(_safe_area)
	levels.finished.connect(menu.show_result)
	Game.message.connect(_on_message)
	Game.toast.connect(toast)
	_shown_money = Game.money
	open_menu()


func _place_gauge(top: float) -> void:
	_gauge.offset_left = -194
	_gauge.offset_right = -22
	_gauge.offset_top = top
	_gauge.offset_bottom = top + 186


## Keeps everything clear of a phone's camera notch.
func _safe_area() -> void:
	if not OS.has_feature("mobile"):
		return
	var screen := Vector2(DisplayServer.screen_get_size())
	var safe := DisplayServer.get_display_safe_area()
	var k := get_viewport().get_visible_rect().size.x / maxf(1.0, screen.x)
	for c: Control in [_play, menu]:
		c.offset_left = maxf(0.0, safe.position.x) * k
		c.offset_right = -maxf(0.0, screen.x - safe.end.x) * k


func _build_corner() -> void:
	var map := Minimap.new()
	map.world = world
	map.player = player
	map.rig = rig
	map.mission = mission
	map.business = business
	map.levels = levels
	map.position = Vector2(22, 18)
	_play.add_child(map)
	_health = _bar("favorite", UI.RED.lightened(0.12), 194)
	_stamina = _bar("bolt", UI.GOLD, 220)
	var card := UI.panel(_play, Color(UI.INK, 0.72), 16, 14)
	card.position = Vector2(206, 20)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := UI.column(card, 0)
	_task = UI.label(col, "", 19)
	_task.custom_minimum_size.x = 340
	_task.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_away = UI.label(col, "", 18, UI.GOLD, 700)


func _bar(symbol: String, color: Color, y: float) -> ProgressBar:
	var l := UI.label(_play, UI.icon(symbol), 20, color)
	l.position = Vector2(20, y - 5)
	var b := ProgressBar.new()
	b.show_percentage = false
	b.add_theme_stylebox_override("fill", UI.box(color, 6, 0))
	b.add_theme_stylebox_override("background", UI.box(Color(UI.INK, 0.72), 6, 0))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play.add_child(b)
	b.position = Vector2(46, y + 5)
	b.size = Vector2(138, 12)
	return b


func _build_money() -> void:
	var col := UI.column(_play, 6)
	col.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	col.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	col.offset_top = 18
	col.offset_right = -22
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for size in [30, 18]:
		var p := UI.panel(col, Color(UI.INK, 0.72), 14, 8)
		p.size_flags_horizontal = Control.SIZE_SHRINK_END
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l := UI.label(p, "", size, UI.GOLD if size == 30 else UI.CREAM, 700 if size == 30 else 500)
		if size == 30:
			_money = l
		else:
			_time = l


func _middle(bottom: float, color: Color) -> PanelContainer:
	var p := UI.panel(_play, color, 16, 14)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.offset_bottom = bottom
	p.offset_top = bottom
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _build_middle() -> void:
	_speech_box = _middle(-104, Color(UI.INK, 0.8))
	_speech = UI.label(_speech_box, "", 22)
	_speech.custom_minimum_size.x = 560
	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_box = _middle(-34, UI.GOLD)
	_prompt = UI.label(_prompt_box, "", 21, UI.INK, 700)
	_cross = UI.label(_play, "+", 40, UI.GOLD, 700)
	_cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_cross.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_cross.grow_vertical = Control.GROW_DIRECTION_BOTH
	_toast = UI.panel(self, Color(UI.INK, 0.96), 18, 16)
	_toast.theme = UI.theme()
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.z_index = 5
	_toast.visible = false
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := UI.row(_toast, 14)
	UI.label(line, "", 38, UI.GOLD).name = "Symbol"
	var words := UI.column(line, -4)
	words.name = "Words"
	UI.label(words, "", 22, UI.GOLD, 700)
	UI.label(words, "", 17, UI.CREAM, 500)


## A notice that drops in from the top. Notices wait for each other.
func toast(title: String, text: String, symbol: String) -> void:
	_toasts.append([title, text, symbol])


func _run_toasts(delta: float) -> void:
	_toast_left -= delta
	if _toast_left > 0.0:
		return
	_toast.visible = not _toasts.is_empty()
	if _toasts.is_empty():
		return
	var t: Array = _toasts.pop_front()
	_toast_left = 3.2
	(_toast.find_child("Symbol", true, false) as Label).text = UI.icon(t[2])
	var words := _toast.find_child("Words", true, false)
	(words.get_child(0) as Label).text = t[0]
	(words.get_child(1) as Label).text = t[1]
	_toast.reset_size()
	_toast.offset_top = -90
	_toast.offset_bottom = -90
	create_tween().tween_method(func(y: float) -> void:
		_toast.offset_top = y
		_toast.offset_bottom = y, -90.0, 122.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- Menu -------------------------------------------------------------------

func start() -> void:
	resume()


func open_menu() -> void:
	main.save_game()
	get_tree().paused = true
	menu.visible = true
	_play.visible = false
	_touch.release()
	menu.show_page("main")
	menu.start_button.grab_focus()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func resume() -> void:
	if levels.over:
		levels.stop()
	started = true
	rig.camera.make_current()
	menu.visible = false
	_play.visible = true
	get_tree().paused = false
	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	# Browsers only allow mouse capture after a click, so clicking the game grabs it.
	if event is InputEventMouseButton and event.pressed and not get_tree().paused \
			and not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event.is_action_pressed("pause"):
		if menu.visible and menu.page != "main":
			if menu.page != "loading":
				menu.go_back()
		elif menu.visible and started:
			resume()
		elif not menu.visible:
			open_menu()
	elif event.is_action_pressed("map") and not levels.active:
		if not menu.visible:
			open_menu()
			menu.show_page("map")
		elif menu.page == "map" and started:
			resume()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and started:
		main.save_game()
	if what == NOTIFICATION_APPLICATION_PAUSED and menu and not menu.visible:
		open_menu()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and menu:  # Android Back button
		if menu.visible and menu.page != "main":
			menu.go_back()
		elif menu.visible:
			get_tree().quit()
		else:
			open_menu()


# --- While playing ------------------------------------------------------------

func _on_message(text: String, seconds: float) -> void:
	_speech.text = text
	_speech_left = seconds
	_speech_box.reset_size()


func clear_speech() -> void:
	_speech_left = 0.0


func _process(delta: float) -> void:
	_run_toasts(delta)
	if get_tree().paused:
		_had_mouse = false
		return
	# In a browser, Esc releases the mouse without sending a key press.
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_had_mouse = true
	elif _had_mouse and OS.has_feature("web"):
		open_menu()
		return
	_speech_left -= delta
	_speech_box.visible = _speech_left > 0.0
	_health.value = Game.health
	_stamina.value = Game.stamina
	_danger.modulate.a = clampf((45.0 - Game.health) / 45.0, 0.0, 0.8)
	_shown_money = Game.money if absf(_shown_money - Game.money) < 1.0 else lerpf(_shown_money, Game.money, 1.0 - exp(-7.0 * delta))
	_money.text = UI.money(roundi(_shown_money))
	var income: int = business.hourly_income()
	_time.text = clock if income == 0 else "+%s / ghanta    %s" % [UI.money(income), clock]
	_cross.visible = levels.active and levels.info.game == "target"
	var task: Node3D = levels if levels.active else mission
	_task.text = task.objective()
	_away.text = "%s %d m" % [UI.icon("location_on"), player.global_position.distance_to(task.target())]
	if Game.waypoint != Vector3.INF and not levels.active:
		var gap := player.global_position.distance_to(Game.waypoint)
		_away.text += "      %s %d m" % [UI.icon("flag"), gap]
		if gap < 10.0:
			Game.waypoint = Vector3.INF
			toast("Pahunch gaye!", "Aapka nishan yahin tha", "flag")
	var v: CharacterBody3D = player.vehicle
	_gauge.visible = v != null
	_gauge.vehicle = v
	var words := _hint()
	_touch.can_act = words.begins_with("[E]")
	if _touch.visible:
		words = words.replace("[E]", "[TALK]" if "Chacha" in words else "[OK]").replace("[F]", "[RIDE]")
	if words != _prompt.text:
		_prompt.text = words
		_prompt_box.reset_size()
	_prompt_box.visible = words != ""


func _hint() -> String:
	if player.vehicle:
		return ""
	if levels.active:
		return {"cricket": "[E] Balla ghumao", "target": "[E] Patthar maaro"}.get(levels.info.game, "")
	if mission.can_talk():
		return "[E] Chacha se baat karo"
	if business.prompt() != "":
		return business.prompt()
	var near: CharacterBody3D = player.nearest_vehicle()
	return "[F] %s" % near.spec.title if near else ""
