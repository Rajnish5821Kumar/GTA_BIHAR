extends Control
## All menu pages: main, districts, garage and clothes, map, achievements, settings, result.

const UI = preload("res://scripts/ui.gd")
const Districts = preload("res://scripts/districts.gd")
const Levels = preload("res://scripts/levels.gd")
const Shop = preload("res://scripts/shop.gd")
const Awards = preload("res://scripts/awards.gd")
const BigMap = preload("res://scripts/bigmap.gd")
const GAME_LOOK := {
	"race": ["flag", Color("d1495b")], "delivery": ["local_shipping", Color("e08e2b")], "collect": ["shopping_basket", Color("5b9a4b")],
	"taxi": ["local_taxi", Color("c9a227")], "fragile": ["egg", Color("8a6bbe")], "chase": ["local_police", Color("3f6fc2")],
	"bull": ["pets", Color("7a5a45")], "cricket": ["sports_cricket", Color("2f9c8f")], "target": ["gps_fixed", Color("c2573a")], "quiz": ["quiz", Color("b0518f")],
}
const QUALITY := ["Low (fast)", "Medium", "High"]
const HELP := "W A S D  move / drive     Mouse  look     Shift  run     Space  jump / handbrake\nE  talk / buy     F  enter or leave vehicle     V  camera     L  lights     H  horn     M  map     Esc  pause"
const TOUCH_HELP := "Left stick  move / drive     Drag on the right  look     Buttons change with what you can do"

var hud: CanvasLayer
var main: Node3D
var page := ""
var start_button: Button
var level_buttons: Array[Button] = []
var result_title: Label
var _pages := {}
var _new_button: Button
var _leave_button: Button
var _map_tile: Button
var _new_sure := false
var _wallets: Array[Label] = []
var _profile: Label
var _gift: Button
var _level_count: Label
var _level_bar: ProgressBar
var _garage_box: VBoxContainer
var _garage_tab := "bike"
var _tabs := {}
var _map: Control
var _places: VBoxContainer
var _awards_grid: GridContainer
var _awards_count: Label
var _quality: Array[Button] = []
var _result_stars: Array[Label] = []
var _result_text: Label
var _next: Button
var _loading: Label
var _eye: Camera3D  # looks at the vehicle or clothes being changed


func _ready() -> void:
	theme = UI.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_eye = Camera3D.new()
	_eye.fov = 42
	_eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	main.add_child(_eye)
	_build_main()
	_build_districts()
	_build_garage()
	_build_map()
	_build_awards()
	_build_settings()
	_build_result()
	_build_loading()


func show_page(title: String) -> void:
	page = title
	for id in _pages:
		_pages[id].visible = id == title
	_new_sure = false
	for w in _wallets:
		w.text = UI.money(Game.money)
	if title != "garage" and _eye.current:
		main.rig.camera.make_current()
	var fill := {"main": _fill_main, "districts": _fill_districts, "garage": _fill_garage, "map": _fill_map, "awards": _fill_awards}
	if fill.has(title):
		fill[title].call()
	var shown: Control = _pages[title]
	shown.modulate.a = 0.0
	create_tween().tween_property(shown, "modulate:a", 1.0, 0.16)


## From any page to the main menu; a finished level is left first.
func go_back() -> void:
	if main.levels.over:
		leave_level()
	else:
		show_page("main")
		start_button.grab_focus()


# --- Building blocks --------------------------------------------------------

func _page(id: String, shade: float) -> Control:
	var p := Control.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.visible = false
	add_child(p)
	_pages[id] = p
	if shade > 0.0:
		var back := ColorRect.new()
		back.color = Color(UI.INK, shade)
		back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		p.add_child(back)
	return p


func _fill_rect(parent: Control, left: float, top: float, right: float, bottom: float) -> MarginContainer:
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [["left", left], ["top", top], ["right", right], ["bottom", bottom]]:
		m.add_theme_constant_override("margin_" + side[0], side[1])
	parent.add_child(m)
	return m


func _header(parent: Control, title: String) -> HBoxContainer:
	var r := UI.row(parent, 16)
	var back := UI.button(r, UI.icon("arrow_back"), go_back, 26, 56)
	back.custom_minimum_size.x = 64
	back.name = "Back"
	var l := UI.label(r, title, 36, UI.GOLD, 800)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return r


func _wallet(parent: Control) -> void:
	var p := UI.panel(parent, Color(UI.INK, 0.85), 16, 10)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_wallets.append(UI.label(p, "", 24, UI.GOLD, 700))


## A panel on the left with the painted border; the game stays visible on the right.
func _side(id: String, width: float) -> VBoxContainer:
	var p := _page(id, 0.0)
	var back := ColorRect.new()
	back.color = Color(UI.INK, 0.94)
	back.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	back.offset_right = width
	p.add_child(back)
	var strip := UI.Strip.new()
	strip.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	strip.offset_left = width
	strip.offset_right = width + 26
	p.add_child(strip)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	m.offset_right = width
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 30 if side in ["left", "right"] else 22)
	p.add_child(m)
	return UI.column(m, 12)


# --- Main menu ---------------------------------------------------------------

func _build_main() -> void:
	var col := _side("main", 470)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	UI.label(col, "GTA BIHAR", 66, UI.GOLD, 800)
	UI.label(col, "गाँव के लड़के से बिहार के सबसे बड़े बिजनेसमैन तक", 18, UI.CREAM, 500)
	start_button = UI.button(col, "", hud.start, 27, 68)
	UI.tint(start_button, UI.GOLD, UI.INK)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	col.add_child(grid)
	for t in [["38 Zila", "flag", "districts"], ["Garage", "two_wheeler", "garage"], ["Map", "map", "map"], ["Kapde", "checkroom", "clothes"], ["Inaam", "emoji_events", "awards"], ["Settings", "settings", "settings"]]:
		var b := UI.button(grid, "", _open.bind(t[2]), 18, 104)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var inside := UI.column(b, -2)
		inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inside.alignment = BoxContainer.ALIGNMENT_CENTER
		inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.label(inside, UI.icon(t[1]), 36, UI.GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UI.label(inside, t[0], 19).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if t[2] == "map":
			_map_tile = b
	_leave_button = UI.button(col, UI.icon("exit_to_app") + "  Level chhodo (leave level)", leave_level, 19, 50)
	UI.tint(_leave_button, UI.RED)
	var low := UI.row(col, 10)
	_new_button = UI.button(low, "New Game", _new_game, 18, 48)
	_new_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not OS.has_feature("web"):
		UI.button(low, "Quit", func() -> void: get_tree().quit(), 18, 48).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI.label(col, "Version 0.4.0   |   Voices: Kokoro-82M (AI generated)", 14, UI.DIM, 500)
	# Player card, bottom right.
	var card := UI.panel(_pages.main, Color(UI.INK, 0.86), 20, 20)
	card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.offset_right = -28
	card.offset_bottom = -28
	var info := UI.column(card, 8)
	info.custom_minimum_size.x = 290
	_wallets.append(UI.label(info, "", 40, UI.GOLD, 800))
	_profile = UI.label(info, "", 18, UI.CREAM, 500)
	_gift = UI.button(info, "", _take_gift, 19, 54)


func _open(id: String) -> void:
	if id in ["garage", "clothes"]:
		_garage_tab = "clothes" if id == "clothes" else "bike"
		id = "garage"
	show_page(id)
	var back := _pages[id].find_child("Back", true, false) as Button
	if back and id != "districts":
		back.grab_focus()


func _fill_main() -> void:
	start_button.text = UI.icon("play_arrow") + ("  Continue" if hud.started or hud.has_save else "  Start Game")
	_new_button.visible = hud.has_save and not hud.started
	_new_button.text = "New Game"
	_leave_button.visible = main.levels.active
	_map_tile.disabled = main.levels.active
	_profile.text = "%s  %d / 38 zile     %s  %d / 114\n%s  %d / %d inaam" % [UI.icon("flag"), Levels.won_count(), UI.icon("star"), Levels.star_total(), UI.icon("emoji_events"), Game.awards.size(), Awards.LIST.size()]
	var ready_now := Game.gift_ready()
	_gift.disabled = not ready_now
	_gift.text = "%s  Aaj ka tohfa: %s" % [UI.icon("card_giftcard"), UI.money(Game.gift_amount())] if ready_now else "Agla tohfa kal milega"
	UI.tint(_gift, UI.GREEN if ready_now else UI.RAISED)


func _take_gift() -> void:
	var got := Game.take_gift()
	if got > 0:
		Audio.ding()
		main.save_game(true)
		show_page("main")


func _new_game() -> void:
	if not _new_sure:
		_new_sure = true
		_new_button.text = "Sab mit jayega. Pakka?"
		return
	main.new_game()
	hud.resume()


# --- Districts ------------------------------------------------------------------

func _build_districts() -> void:
	var col := UI.column(_fill_rect(_page("districts", 0.93), 36, 22, 36, 18), 12)
	var head := _header(col, "38 Zila")
	_level_count = UI.label(head, "", 21)
	_wallet(head)
	_level_bar = ProgressBar.new()
	_level_bar.max_value = 38
	_level_bar.show_percentage = false
	_level_bar.custom_minimum_size.y = 10
	col.add_child(_level_bar)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	for i in Districts.LIST.size():
		var d := Districts.info(i)
		var b := UI.button(grid, "", start_level.bind(i), 18, 116)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.mouse_filter = Control.MOUSE_FILTER_PASS  # lets a finger drag scroll the list
		var line := UI.row(b, 12)
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var chip := UI.panel(line, GAME_LOOK[d.game][1], 14, 0)
		chip.custom_minimum_size = Vector2(58, 58)
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var symbol := UI.label(chip, "", 34, Color.WHITE)
		symbol.name = "Symbol"
		symbol.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		symbol.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var words := UI.column(line, -4)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title := UI.label(words, "%d. %s" % [i + 1, d.name], 21, UI.CREAM, 700)
		title.clip_text = true
		UI.label(words, "%s  -  %s" % [d.hindi, Districts.KINDS[d.game]], 17, UI.DIM, 500).clip_text = true
		UI.label(words, "", 22, UI.GOLD).name = "Stars"
		level_buttons.append(b)


func _fill_districts() -> void:
	var first := -1
	for i in level_buttons.size():
		var b := level_buttons[i]
		var open: bool = Levels.is_open(i)
		b.disabled = not open
		var chip: Label = b.find_child("Symbol", true, false)
		chip.text = UI.icon(GAME_LOOK[Districts.LIST[i][3]][0] if open else "lock")
		(b.find_child("Stars", true, false) as Label).text = UI.stars(Levels.stars(i)) if open else "Band hai"
		b.get_child(0).modulate.a = 1.0 if open else 0.42
		if first < 0 and open and Levels.stars(i) == 0:
			first = i
	_level_count.text = "%s %d / 38      %s %d / 114" % [UI.icon("flag"), Levels.won_count(), UI.icon("star"), Levels.star_total()]
	_level_bar.value = Levels.won_count()
	level_buttons[maxi(first, 0)].grab_focus.call_deferred()


func _build_loading() -> void:
	var p := _page("loading", 1.0)
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.add_child(mid)
	_loading = UI.label(mid, "", 34, UI.GOLD, 700)
	_loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Shows the district's name while its map is being built.
func start_level(i: int) -> void:
	var d := Districts.info(i)
	_loading.text = "%s  %s\n%s\nTaiyar ho raha hai..." % [d.name.to_upper(), d.hindi, d.place]
	show_page("loading")
	_pages.loading.modulate.a = 1.0
	await get_tree().process_frame
	await get_tree().process_frame
	hud.clear_speech()
	main.levels.begin(i)
	hud.resume()


func leave_level() -> void:
	main.levels.stop()
	hud.clear_speech()
	hud.resume()


# --- Garage and clothes -------------------------------------------------------------

func _build_garage() -> void:
	var col := _side("garage", 640)
	_wallet(_header(col, "Garage"))
	var tabs := UI.row(col, 8)
	for t in [["bike", "two_wheeler", "Raftaar"], ["suv", "directions_car", "Bison"], ["clothes", "checkroom", "Kapde"]]:
		var b := UI.button(tabs, UI.icon(t[1]) + "  " + t[2], _pick_tab.bind(t[0]), 19, 52)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_tabs[t[0]] = b
	_garage_box = UI.column(col, 12)


func _pick_tab(id: String) -> void:
	_garage_tab = id
	_fill_garage()


func _fill_garage() -> void:
	for id in _tabs:
		UI.tint(_tabs[id], UI.GOLD if id == _garage_tab else UI.RAISED, UI.INK if id == _garage_tab else UI.CREAM)
	for c in _garage_box.get_children():
		_garage_box.remove_child(c)
		c.queue_free()
	for w in _wallets:
		w.text = UI.money(Game.money)
	if _garage_tab == "clothes":
		_fill_clothes()
	else:
		_fill_vehicle(_garage_tab)
	_look()


func _fill_vehicle(kind: String) -> void:
	var g: Dictionary = Game.garage[kind]
	var v: CharacterBody3D = main.bike if kind == "bike" else main.suv
	for part in Shop.UPGRADES:
		var u: Array = Shop.UPGRADES[part]
		var level := int(g[part])
		var line := _card(u[2], u[0], u[1])
		UI.label(line, "%d / 3" % level, 20, UI.GOLD, 700)
		var full := level >= Shop.TOP
		_buy(line, "Full" if full else UI.money(Shop.upgrade_price(kind, part)), full, Shop.upgrade_price(kind, part), func() -> void:
			_done(Shop.buy_upgrade(kind, part)))
	var bill := Shop.service_price(v)
	var fix := _card("build", "Service", "Marammat aur full petrol")
	_buy(fix, "Theek hai" if bill == 0 else UI.money(bill), bill == 0, bill, func() -> void: _done(Shop.service(v)))
	UI.label(_garage_box, "Rang  (naya rang %s)" % UI.money(Shop.PAINT_PRICE), 19, UI.DIM)
	_swatches(Shop.PAINTS, int(g.paint), g.paints, func(n: int) -> void: _done(Shop.pick_paint(kind, n)))


func _fill_clothes() -> void:
	UI.label(_garage_box, "Kurta  (naya %s)" % UI.money(Shop.CLOTH_PRICE), 19, UI.DIM)
	_swatches(Shop.CLOTHES, int(Game.outfit.color), Game.outfit.owned, func(n: int) -> void: _done(Shop.pick_cloth(n)))
	for id in Shop.EXTRAS:
		var state := int(Game.outfit[id])
		var line := _card("visibility" if id == "chashma" else "face", Shop.EXTRAS[id][0], ["Kharido aur pehno", "Aapke paas hai", "Pehna hua hai"][state])
		_buy(line, [UI.money(Shop.EXTRAS[id][1]), "Pehno", "Utaro"][state], false, Shop.EXTRAS[id][1] if state == 0 else 0, func() -> void: _done(Shop.pick_extra(id)))


func _card(symbol: String, title: String, text: String) -> HBoxContainer:
	var line := UI.row(UI.panel(_garage_box, UI.PANEL, 14, 10), 14)
	var mark := UI.label(line, UI.icon(symbol), 32, UI.GOLD)
	mark.custom_minimum_size.x = 40
	var words := UI.column(line, -6)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI.label(words, title, 21, UI.CREAM, 700)
	UI.label(words, text, 18, UI.DIM, 500)
	return line


func _buy(line: Control, words: String, off: bool, price: int, action: Callable) -> void:
	var b := UI.button(line, words, action, 19, 50)
	b.custom_minimum_size.x = 122
	b.disabled = off
	if not off:
		UI.tint(b, UI.GREEN if Game.money >= price else UI.RAISED)


func _swatches(list: Array, chosen: int, owned: Array, action: Callable) -> void:
	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 9)
	_garage_box.add_child(grid)
	for n in list.size():
		var b := UI.button(grid, "", action.bind(n), 24, 62)
		b.custom_minimum_size.x = 64
		b.tooltip_text = list[n][0]
		var c: Color = list[n][1]
		b.text = UI.icon("check_circle") if n == chosen else ("" if Shop.has(owned, n) else UI.icon("lock"))
		UI.tint(b, c.lightened(0.12), UI.INK if c.get_luminance() > 0.35 else UI.CREAM)
		if n == chosen:
			b.add_theme_stylebox_override("normal", UI.box(c.lightened(0.12), 14, 12, UI.CREAM, 3))


func _done(ok: bool) -> void:
	if ok:
		Audio.ding()
		main.apply_looks()
		main.save_game(true)
	else:
		hud.toast("Paisa kam hai", "Kaam ya zile jeet kar paisa kamao", "storefront")
	_fill_garage()


func _look() -> void:
	var at: Node3D = main.player.body if _garage_tab == "clothes" else (main.bike if _garage_tab == "bike" else main.suv)
	if _garage_tab != "clothes" and main.levels.ride and main.levels.ride.kind == _garage_tab:
		at = main.levels.ride
	var far: float = {"bike": 3.9, "suv": 8.2, "clothes": 3.3}[_garage_tab]
	var aim: Vector3 = at.global_position + Vector3(0, 0.95 if _garage_tab == "clothes" else 0.7, 0)
	var turn := 0.45 if _garage_tab == "clothes" else 0.75
	var ahead := -at.global_basis.z.normalized().rotated(Vector3.UP, turn)
	_eye.h_offset = -far * 0.22
	_eye.look_at_from_position(aim + ahead * far + Vector3(0, far * 0.16, 0), aim)
	_eye.make_current()
	main.player.body.visible = _garage_tab == "clothes" or main.player.vehicle == null or main.player.vehicle.spec.open


# --- Map -----------------------------------------------------------------------------

func _build_map() -> void:
	var col := UI.column(_fill_rect(_page("map", 0.95), 36, 22, 36, 22), 12)
	_wallet(_header(col, "Naksha"))
	var line := UI.row(col, 18)
	line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := UI.column(line, 6)
	left.custom_minimum_size.x = 316
	UI.label(left, "Auto se jao", 24, UI.CREAM, 700)
	_places = UI.column(left, 7)
	UI.label(left, "Naksha chhuo: nishan lagao.\nNishan chhuo: hatao.", 18, UI.DIM, 500)
	var frame := UI.panel(line, UI.GOLD, 14, 4)
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map = BigMap.new()
	_map.main = main
	frame.add_child(_map)


func _fill_map() -> void:
	for c in _places.get_children():
		_places.remove_child(c)
		c.queue_free()
	for p in main.PLACES:
		var fare: int = main.fare(p[1])
		var b := UI.button(_places, "%s  %s" % [UI.icon(p[2]), p[0]], _travel.bind(p), 18, 50)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var cost := UI.label(b, UI.money(fare) if fare > 0 else "Yahin", 18, UI.GOLD, 700)
		cost.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		cost.offset_left = -90
		cost.offset_right = -14
		cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cost.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.disabled = fare == 0 or Game.money < fare
	_map.queue_redraw()


func _travel(p: Array) -> void:
	if main.travel(p):
		hud.resume()
		hud.toast(p[0], "Auto ne pahuncha diya", "local_taxi")


# --- Achievements -----------------------------------------------------------------------

func _build_awards() -> void:
	var col := UI.column(_fill_rect(_page("awards", 0.95), 36, 22, 36, 18), 14)
	var head := _header(col, "Inaam")
	_awards_count = UI.label(head, "", 22)
	_wallet(head)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_awards_grid = GridContainer.new()
	_awards_grid.columns = 3
	_awards_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_awards_grid.add_theme_constant_override("h_separation", 12)
	_awards_grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(_awards_grid)


func _fill_awards() -> void:
	for c in _awards_grid.get_children():
		_awards_grid.remove_child(c)
		c.queue_free()
	_awards_count.text = "%d / %d" % [Game.awards.size(), Awards.LIST.size()]
	for id in Awards.LIST:
		var a: Array = Awards.LIST[id]
		var won: bool = Game.awards.has(id)
		var p := UI.panel(_awards_grid, UI.PANEL, 16, 14)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.mouse_filter = Control.MOUSE_FILTER_PASS
		var line := UI.row(p, 14)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.label(line, UI.icon(a[2]), 42, UI.GOLD if won else UI.DIM.darkened(0.3))
		var words := UI.column(line, 0)
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UI.label(words, a[0], 21, UI.CREAM, 700)
		UI.label(words, a[1], 18, UI.DIM, 500)
		if won:
			UI.label(words, "%s  Mil gaya" % UI.icon("check_circle"), 17, UI.GREEN)
		else:
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.custom_minimum_size.y = 9
			bar.max_value = a[4]
			bar.value = Awards.progress(id)
			words.add_child(bar)
			UI.label(words, "%d / %d     Inaam %s" % [mini(int(Awards.progress(id)), a[4]), a[4], UI.money(a[5])], 18, UI.GOLD)


# --- Settings ------------------------------------------------------------------------------

func _build_settings() -> void:
	var col := UI.column(_fill_rect(_page("settings", 0.95), 36, 22, 36, 18), 16)
	_header(col, "Settings")
	var line := UI.row(col, 22)
	line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sound := UI.column(UI.panel(line, UI.PANEL, 18, 24), 14)
	sound.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI.label(sound, UI.icon("volume_up") + "  Awaaz", 26, UI.CREAM, 700)
	for item in [["Master volume", "Master"], ["Dialogue", "Voice"], ["Vehicles", "Vehicle"], ["Surroundings", "Ambience"], ["Music", "Music"]]:
		_slider(sound, item[0], Audio.volumes[item[1]], 0.0, 1.0, func(value: float) -> void: Audio.set_volume(item[1], value))
	var view := UI.column(UI.panel(line, UI.PANEL, 18, 24), 14)
	view.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI.label(view, UI.icon("visibility") + "  Graphics", 26, UI.CREAM, 700)
	var levels := UI.row(view, 8)
	for n in 3:
		var b := UI.button(levels, QUALITY[n], _set_quality.bind(n), 18, 54)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_quality.append(b)
	if not OS.has_feature("mobile"):
		UI.button(view, UI.icon("fullscreen") + "  Fullscreen", _toggle_fullscreen, 19)
	_slider(view, "Camera speed", Game.look_speed, 0.4, 2.0, Game.set_look_speed)
	UI.label(view, "Controls", 22, UI.CREAM, 700)
	var help := UI.label(view, TOUCH_HELP if DisplayServer.is_touchscreen_available() else HELP, 19, UI.DIM, 500)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mark_quality()


func _slider(parent: Control, title: String, value: float, low: float, high: float, action: Callable) -> void:
	var line := UI.row(parent, 16)
	var l := UI.label(line, title, 19)
	l.custom_minimum_size.x = 150
	var s := HSlider.new()
	s.min_value = low
	s.max_value = high
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(180, 46)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(s)
	var number := UI.label(line, "%d%%" % roundi(value * 100), 18, UI.GOLD)
	number.custom_minimum_size.x = 58
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s.value_changed.connect(func(v: float) -> void:
		number.text = "%d%%" % roundi(v * 100)
		action.call(v))


func _set_quality(n: int) -> void:
	Game.set_quality(n)
	_mark_quality()


func _mark_quality() -> void:
	for n in 3:
		UI.tint(_quality[n], UI.GOLD if n == Game.quality else UI.RAISED, UI.INK if n == Game.quality else UI.CREAM)


func _toggle_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


# --- Level result -----------------------------------------------------------------------------

func _build_result() -> void:
	var p := _page("result", 0.55)
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.add_child(mid)
	var col := UI.column(UI.panel(mid, Color(UI.INK, 0.96), 26, 34), 12)
	col.custom_minimum_size.x = 520
	result_title = UI.label(col, "", 38, UI.GOLD, 800)
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var line := UI.row(col, 18)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	for n in 3:
		var s := UI.label(line, "", 84, UI.GOLD)
		s.pivot_offset = Vector2(42, 60)
		_result_stars.append(s)
	_result_text = UI.label(col, "", 21)
	_result_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_next = UI.button(col, UI.icon("play_arrow") + "  Agla zila", func() -> void: start_level(main.levels.index + 1), 24, 62)
	UI.tint(_next, UI.GOLD, UI.INK)
	var again := UI.button(col, UI.icon("replay") + "  Phir se khelo", func() -> void: start_level(main.levels.index), 21, 56)
	again.name = "Again"
	var low := UI.row(col, 10)
	UI.button(low, "Saare zile", show_page.bind("districts"), 19, 52).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI.button(low, "Free roam", leave_level, 19, 52).size_flags_horizontal = Control.SIZE_EXPAND_FILL


func show_result(won: bool, stars: int, reward: int) -> void:
	hud.open_menu()
	show_page("result")
	result_title.text = "%s JEET LIYA!" % main.levels.info.name.to_upper() if won else "%s: PHIR SE KOSHISH KARO" % main.levels.info.name.to_upper()
	_result_text.text = "Inaam %s        Jeete %d / 38" % [UI.money(reward), Levels.won_count()]
	for n in 3:
		var s := _result_stars[n]
		s.text = UI.icon("star" if n < stars else "star_border")
		s.modulate = Color.WHITE if n < stars else Color(1, 1, 1, 0.35)
		if n < stars:  # stars pop in one after another
			s.scale = Vector2.ZERO
			var pop := create_tween()
			pop.tween_interval(0.2 + n * 0.25)
			pop.tween_property(s, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			pop.parallel().tween_callback(Audio.click)
		else:
			s.scale = Vector2.ONE
	_next.visible = main.levels.index < 37 and Levels.is_open(main.levels.index + 1)
	(_next if won and _next.visible else _pages.result.find_child("Again", true, false) as Button).grab_focus()
