extends Control
## Full map of the world. Touch it to set a marker; touch the marker to remove it.

const UI = preload("res://scripts/ui.gd")
const LAND := Rect2(-175, -270, 1250, 640)

var main: Node3D


func _ready() -> void:
	clip_contents = true
	resized.connect(queue_redraw)


func _fit() -> float:
	return minf(size.x / LAND.size.x, size.y / LAND.size.y)


func spot(p: Vector3) -> Vector2:
	return (Vector2(p.x, p.z) - LAND.get_center()) * _fit() + size / 2.0


func place(at: Vector2) -> Vector3:
	var p := (at - size / 2.0) / _fit() + LAND.get_center()
	return Vector3(clampf(p.x, -155, 1055), 0, clampf(p.y, -255, 232))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Game.waypoint != Vector3.INF and spot(Game.waypoint).distance_to(event.position) < 22.0:
			Game.waypoint = Vector3.INF
		else:
			Game.waypoint = place(event.position)
		Audio.click()
		queue_redraw()


func _draw() -> void:
	var k := _fit()
	draw_rect(Rect2(Vector2.ZERO, size), Color("4b6b3c"))
	var a := spot(Vector3(-175, 0, 0))
	var b := spot(Vector3(1075, 0, 0))
	draw_rect(Rect2(0, spot(Vector3(0, 0, 236)).y, size.x, size.y), Color("c9b98c"))
	draw_rect(Rect2(0, spot(Vector3(0, 0, 246)).y, size.x, size.y), Color("3d7fa6"))
	draw_rect(Rect2(spot(Vector3(632, 0, -188)), Vector2(376, 376) * k), Color("8d8472"))
	draw_rect(Rect2(spot(Vector3(-150, 0, -80)), Vector2(235, 160) * k), Color("6d8547"))
	for r in main.world.roads:
		draw_line(spot(Vector3(r[0].x, 0, r[0].y)), spot(Vector3(r[1].x, 0, r[1].y)), Color("ecdcb8"), maxf(3.0, r[2] * k))
	_words("GANGA", Vector3(450, 0, 300), Color("dff1fb"), 22)
	_words("GAON", Vector3(-60, 0, -120), UI.CREAM, 20)
	_words("HIGHWAY", Vector3(330, 0, -24), UI.CREAM, 16)
	_words("PATNA", Vector3(820, 0, -205), UI.CREAM, 22)
	for p in main.PLACES:
		_pin(p[1], UI.icon(p[2]), UI.INK, UI.CREAM)
	for id in main.business.LIST:
		if main.business.level(id) > 0:
			_pin(main.business.LIST[id].at, UI.icon("storefront"), UI.GREEN, UI.CREAM)
	_pin(main.bike.global_position, UI.icon("two_wheeler"), UI.BLUE, UI.CREAM)
	_pin(main.suv.global_position, UI.icon("directions_car"), UI.BLUE, UI.CREAM)
	_pin(main.mission.target(), UI.icon("star"), UI.GOLD, UI.INK)
	if Game.waypoint != Vector3.INF:
		_pin(Game.waypoint, UI.icon("flag"), UI.RED, UI.CREAM)
	var me := spot(main.player.global_position)
	draw_circle(me, 13, UI.INK)
	draw_circle(me, 10, Color.WHITE)
	draw_circle(me, 6, UI.RED)


func _words(words: String, at: Vector3, color: Color, points: int) -> void:
	draw_string_outline(UI.font(700), spot(at) - Vector2(100, 0), words, HORIZONTAL_ALIGNMENT_CENTER, 200, points, 6, UI.INK)
	draw_string(UI.font(700), spot(at) - Vector2(100, 0), words, HORIZONTAL_ALIGNMENT_CENTER, 200, points, color)


func _pin(at: Vector3, symbol: String, back: Color, ink: Color) -> void:
	var p := spot(at)
	draw_circle(p, 16, Color(UI.INK, 0.5))
	draw_circle(p, 14, back)
	draw_string(UI.font(), p + Vector2(-14, 7), symbol, HORIZONTAL_ALIGNMENT_CENTER, 28, 18, ink)
