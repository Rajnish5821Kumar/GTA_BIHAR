extends CanvasLayer
## HUD, main menu and pause menu.

const Minimap = preload("res://scripts/minimap.gd")
const Touch = preload("res://scripts/touch.gd")
const Districts = preload("res://scripts/districts.gd")
const Levels = preload("res://scripts/levels.gd")
const HELP := "W A S D  move / drive      Mouse  look      Shift  run      Space  jump / handbrake\nE  talk / buy      F  enter or leave vehicle      V  camera      L  lights      H  horn      Esc  pause"
const QUALITY := ["Graphics: Low (fast)", "Graphics: Medium", "Graphics: High"]
const TOUCH_HELP := "Left stick  move / drive      Drag right side  look\nTALK / BUY  near Chacha or a business      RIDE  enter or leave vehicle      II  pause"

var world: Node3D
var player: CharacterBody3D
var rig: Node3D
var mission: Node3D
var business: Node3D
var levels: Node3D
var load_game: Callable
var save_game: Callable
var clock := ""
var started := false
var _play: Control
var _menu: Control
var _start_button: Button
var _new_button: Button
var _quality_button: Button
var _main_page: Control
var _sound_page: Control
var _level_page: Control
var _result_page: Control
var _level_buttons: Array[Button] = []
var _level_count: Label
var _result_title: Label
var _result_stars: Label
var _result_text: Label
var _next_button: Button
var _leave_button: Button
var _cross: Label
var _new_sure := false
var _has_save := false
var _touch: Control
var _money: Label
var _time: Label
var _objective: Label
var _prompt: Label
var _speech: Label
var _speed: Label
var _health: ProgressBar
var _stamina: ProgressBar
var _speech_left := 0.0
var _had_mouse := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_play = _full(Control.new())
	var map := Minimap.new()
	map.world = world
	map.player = player
	map.rig = rig
	map.mission = mission
	map.business = business
	map.levels = levels
	map.position = Vector2(22, 22)
	_play.add_child(map)
	_health = _bar(Color(0.3, 0.75, 0.3), Vector2(22, 196))
	_stamina = _bar(Color(0.95, 0.7, 0.2), Vector2(22, 212))
	_money = _label(34, Color(0.55, 0.95, 0.5), Control.PRESET_TOP_RIGHT, Rect2(-320, 16, 300, 44), HORIZONTAL_ALIGNMENT_RIGHT)
	_time = _label(20, Color.WHITE, Control.PRESET_TOP_RIGHT, Rect2(-320, 60, 300, 28), HORIZONTAL_ALIGNMENT_RIGHT)
	_speed = _label(26, Color.WHITE, Control.PRESET_TOP_RIGHT, Rect2(-420, 92, 400, 100), HORIZONTAL_ALIGNMENT_RIGHT)
	_objective = _label(20, Color(1, 0.88, 0.4), Control.PRESET_TOP_LEFT, Rect2(200, 24, 560, 60), HORIZONTAL_ALIGNMENT_LEFT)
	_prompt = _label(24, Color.WHITE, Control.PRESET_CENTER_BOTTOM, Rect2(-300, -120, 600, 40), HORIZONTAL_ALIGNMENT_CENTER)
	_speech = _label(23, Color.WHITE, Control.PRESET_CENTER_BOTTOM, Rect2(-330, -270, 660, 140), HORIZONTAL_ALIGNMENT_CENTER)
	_cross = _label(34, Color(1, 0.95, 0.5), Control.PRESET_CENTER, Rect2(-30, -25, 60, 50), HORIZONTAL_ALIGNMENT_CENTER)
	_cross.text = "+"
	_cross.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_touch = Touch.new()
	_touch.rig = rig
	_touch.player = player
	_play.add_child(_touch)
	_touch.visible = DisplayServer.is_touchscreen_available()
	_build_menu()
	levels.finished.connect(_show_result)
	Game.message.connect(_on_message)
	Game.money_changed.connect(func(_m: int) -> void: _refresh_money())
	_refresh_money()
	_open_menu()


func _full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


func _label(size: int, color: Color, preset: int, rect: Rect2, align: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 7)
	l.horizontal_alignment = align as HorizontalAlignment
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_play.add_child(l)
	l.set_anchors_preset(preset as Control.LayoutPreset)
	l.offset_left = rect.position.x
	l.offset_top = rect.position.y
	l.offset_right = rect.end.x
	l.offset_bottom = rect.end.y
	return l


func _bar(color: Color, pos: Vector2) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.position = pos
	b.custom_minimum_size = Vector2(164, 11)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.55)
	b.add_theme_stylebox_override("fill", fill)
	b.add_theme_stylebox_override("background", back)
	b.add_theme_font_size_override("font_size", 1)
	_play.add_child(b)
	b.size = Vector2(164, 11)
	return b


func _build_menu() -> void:
	_menu = _full(Control.new())
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.07, 0.06, 0.62)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(center)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	center.add_child(col)
	_main_page = col
	_build_sound_page(center)
	_build_level_page(center)
	_build_result_page(center)
	_menu_text(col, "GTA BIHAR", 84, Color(1, 0.7, 0.15))
	_menu_text(col, "Gaon ke ladke se Bihar ke sabse bade businessman tak", 24, Color.WHITE)
	var saved := Game.read_save()
	_has_save = not saved.is_empty()
	Game.districts = saved.get("districts", {})
	_start_button = _menu_button(col, "Start Game", _start)
	_new_button = _menu_button(col, "New Game", _new_game)
	_menu_button(col, "38 Zila - Levels", _show_levels)
	_leave_button = _menu_button(col, "Leave this level", _leave_level)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	_quality_button = _menu_button(row, "", _next_quality)
	_quality_button.text = QUALITY[Game.quality]
	if not OS.has_feature("mobile"):
		_menu_button(row, "Fullscreen", _toggle_fullscreen).custom_minimum_size.x = 170
	_menu_button(row, "Sound", _show_sound.bind(true)).custom_minimum_size.x = 130
	if not OS.has_feature("web"):
		_menu_button(col, "Quit", func() -> void: get_tree().quit())
	_menu_text(col, TOUCH_HELP if DisplayServer.is_touchscreen_available() else HELP, 17, Color(0.85, 0.88, 0.85))
	_menu_text(col, "Version 0.3.0   |   Voices: Kokoro-82M (AI generated)", 14, Color(0.7, 0.7, 0.7))


func _build_sound_page(center: Control) -> void:
	_sound_page = VBoxContainer.new()
	_sound_page.add_theme_constant_override("separation", 16)
	center.add_child(_sound_page)
	_menu_text(_sound_page, "Sound", 48, Color(1, 0.7, 0.15))
	for item in [["Master volume", "Master"], ["Dialogue", "Voice"], ["Vehicles", "Vehicle"], ["Surroundings", "Ambience"], ["Music", "Music"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 20)
		_sound_page.add_child(row)
		var name_label := Label.new()
		name_label.text = item[0]
		name_label.custom_minimum_size = Vector2(190, 44)
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.add_theme_font_size_override("font_size", 22)
		row.add_child(name_label)
		var slider := HSlider.new()
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = Audio.volumes[item[1]]
		slider.custom_minimum_size = Vector2(340, 44)
		slider.value_changed.connect(func(value: float) -> void: Audio.set_volume(item[1], value))
		row.add_child(slider)
	_menu_button(_sound_page, "Back", _show_sound.bind(false))
	_sound_page.visible = false


func _show_page(page: Control) -> void:
	for p in [_main_page, _sound_page, _level_page, _result_page]:
		p.visible = p == page


func _show_sound(on: bool) -> void:
	_show_page(_sound_page if on else _main_page)


func _build_level_page(center: Control) -> void:
	_level_page = VBoxContainer.new()
	_level_page.add_theme_constant_override("separation", 10)
	center.add_child(_level_page)
	_menu_text(_level_page, "38 ZILA, 38 LEVEL", 40, Color(1, 0.7, 0.15))
	_level_count = _menu_text(_level_page, "", 20, Color.WHITE)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1010, 480)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_level_page.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	for i in Districts.LIST.size():
		var b := _menu_button(grid, "", _start_level.bind(i))
		b.custom_minimum_size = Vector2(240, 92)
		b.add_theme_font_size_override("font_size", 18)
		b.mouse_filter = Control.MOUSE_FILTER_PASS  # lets a finger drag scroll the list
		_level_buttons.append(b)
	_menu_button(_level_page, "Back", _show_sound.bind(false))
	_level_page.visible = false


func _show_levels() -> void:
	for i in _level_buttons.size():
		var d := Districts.info(i)
		var b := _level_buttons[i]
		var open: bool = Levels.is_open(i)
		b.disabled = not open
		b.text = "%d. %s\n%s\n%s" % [i + 1, d.name, Districts.KINDS[d.game], star_text(Levels.stars(i)) if open else "Band hai (locked)"]
	_level_count.text = "Jeete: %d / 38      Stars: %d / 114" % [Levels.won_count(), Levels.star_total()]
	_show_page(_level_page)
	for i in _level_buttons.size():
		if Levels.is_open(i) and Levels.stars(i) == 0:
			_level_buttons[i].grab_focus.call_deferred()
			break


static func star_text(n: int) -> String:
	return "★".repeat(n) + "☆".repeat(3 - n)


func _start_level(i: int) -> void:
	if not started and _has_save:
		load_game.call()
	_speech_left = 0.0
	levels.begin(i)
	resume()


func _leave_level() -> void:
	levels.stop()
	_speech_left = 0.0
	resume()


func _build_result_page(center: Control) -> void:
	_result_page = VBoxContainer.new()
	_result_page.add_theme_constant_override("separation", 14)
	center.add_child(_result_page)
	_result_title = _menu_text(_result_page, "", 46, Color(1, 0.7, 0.15))
	_result_stars = _menu_text(_result_page, "", 72, Color(1, 0.85, 0.2))
	_result_text = _menu_text(_result_page, "", 22, Color.WHITE)
	_next_button = _menu_button(_result_page, "Next district", func() -> void: _start_level(levels.index + 1))
	_menu_button(_result_page, "Play again", func() -> void: _start_level(levels.index))
	_menu_button(_result_page, "All districts", _show_levels)
	_menu_button(_result_page, "Back to free roam", _leave_level)
	_result_page.visible = false


func _show_result(won: bool, stars: int, reward: int) -> void:
	_open_menu()
	_result_title.text = "%s JEET LIYA!" % levels.info.name.to_upper() if won else "%s - PHIR SE KOSHISH KARO" % levels.info.name.to_upper()
	_result_stars.text = star_text(stars)
	_result_text.text = "Inaam: Rs %d      Jeete: %d / 38" % [reward, Levels.won_count()]
	_next_button.visible = levels.index < 37 and Levels.is_open(levels.index + 1)
	_show_page(_result_page)
	(_next_button if won and _next_button.visible else _result_page.get_child(4)).grab_focus()


func _menu_text(parent: Control, words: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = words
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func _menu_button(parent: Control, words: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = words
	b.custom_minimum_size = Vector2(300, 52)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _start() -> void:
	if not started and _has_save:
		load_game.call()
	resume()


func _new_game() -> void:
	if not _new_sure:
		_new_sure = true
		_new_button.text = "Purana game mit jayega. Pakka?"
		return
	Game.districts = {}
	resume()


func _next_quality() -> void:
	Game.set_quality((Game.quality + 1) % 3)
	_quality_button.text = QUALITY[Game.quality]


func _toggle_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _open_menu() -> void:
	_show_sound(false)
	save_game.call()
	get_tree().paused = true
	_menu.visible = true
	_play.visible = false
	_touch.release()
	_start_button.text = "Continue" if started or _has_save else "Start Game"
	_quality_button.text = QUALITY[Game.quality]
	_new_button.visible = _has_save and not started
	_leave_button.visible = levels.active
	_start_button.grab_focus()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func resume() -> void:
	if levels.over:
		levels.stop()
	started = true
	_menu.visible = false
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
		if _menu.visible and not _main_page.visible:
			_go_back()
		elif _menu.visible and started:
			resume()
		elif not _menu.visible:
			_open_menu()


## From a sub-page to the main menu; a finished level is left first.
func _go_back() -> void:
	if levels.over:
		_leave_level()
	else:
		_show_page(_main_page)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and started:
		save_game.call()
	if what == NOTIFICATION_APPLICATION_PAUSED and _menu and not _menu.visible:
		_open_menu()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and _menu:  # Android Back button
		if _menu.visible and not _main_page.visible:
			_go_back()
		elif _menu.visible:
			get_tree().quit()
		else:
			_open_menu()


func _on_message(text: String, seconds: float) -> void:
	_speech.text = text
	_speech_left = seconds


func _refresh_money() -> void:
	_money.text = "Rs %d" % Game.money


func _process(delta: float) -> void:
	if get_tree().paused:
		_had_mouse = false
		return
	# In a browser, Esc releases the mouse without sending a key press.
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_had_mouse = true
	elif _had_mouse and OS.has_feature("web"):
		_open_menu()
		return
	_speech_left -= delta
	_speech.visible = _speech_left > 0.0
	_health.value = Game.health
	_stamina.value = Game.stamina
	var income: int = business.hourly_income()
	_time.text = clock if income == 0 else "+Rs %d / ghanta    %s" % [income, clock]
	_cross.visible = levels.active and levels.info.game == "target"
	var task: Node3D = levels if levels.active else mission
	var away := player.global_position.distance_to(task.target())
	_objective.text = "%s\n%d m" % [task.objective(), away]
	var v: CharacterBody3D = player.vehicle
	_speed.visible = v != null
	_prompt.text = ""
	if v:
		_speed.text = "%d km/h\n%s\nFuel %d%%   Damage %d%%" % [absf(v.speed()) * 3.6, v.spec.title, v.fuel, v.damage]
	elif levels.active:
		if levels.info.game in ["cricket", "target"]:
			_prompt.text = "[E] %s" % ("Balla ghumao" if levels.info.game == "cricket" else "Patthar maaro")
	elif mission.can_talk():
		_prompt.text = "[E] Chacha se baat karo"
	elif business.prompt() != "":
		_prompt.text = business.prompt()
	else:
		var near: CharacterBody3D = player.nearest_vehicle()
		if near:
			_prompt.text = "[F] %s" % near.spec.title
	if _touch.visible:
		_prompt.text = _prompt.text.replace("[E] Chacha", "[TALK] Chacha").replace("[E] Balla", "[TALK] Balla").replace("[E] Patthar", "[TALK] Patthar").replace("[E]", "[BUY]").replace("[F]", "[RIDE]")
