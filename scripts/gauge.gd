extends Control
## Speedometer with gear, petrol and vehicle condition.

const UI = preload("res://scripts/ui.gd")

var vehicle: CharacterBody3D
var _shown := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(172, 186)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if vehicle:
		_shown = lerpf(_shown, absf(vehicle.speed()) * 3.6, 1.0 - exp(-10.0 * delta))
		queue_redraw()


func _draw() -> void:
	if vehicle == null:
		return
	var c := Vector2(86, 84)
	draw_circle(c, 82, Color(UI.INK, 0.78))
	var from := PI * 0.8
	var sweep := PI * 1.4
	var part := clampf(_shown / (vehicle.spec.top * 3.6), 0.0, 1.0)
	draw_arc(c, 70, from, from + sweep, 48, Color(1, 1, 1, 0.14), 9, true)
	if part > 0.01:
		draw_arc(c, 70, from, from + sweep * part, 48, UI.GOLD.lerp(UI.RED, smoothstep(0.7, 1.0, part)), 9, true)
	_centre(str(roundi(_shown)), c + Vector2(0, 14), 44, UI.CREAM, 700)
	_centre("km/h", c + Vector2(0, 33), 15, UI.DIM, 500)
	_centre("Gear %d" % maxi(1, vehicle.gear), c + Vector2(0, -28), 15, UI.GOLD, 600)
	_bar(Vector2(16, 154), UI.icon("local_gas_station"), vehicle.fuel / 100.0, UI.GREEN)
	_bar(Vector2(96, 154), UI.icon("build"), 1.0 - vehicle.damage / 100.0, UI.BLUE)


func _centre(words: String, at: Vector2, points: int, color: Color, weight: int) -> void:
	draw_string(UI.font(weight), at - Vector2(80, 0), words, HORIZONTAL_ALIGNMENT_CENTER, 160, points, color)


func _bar(at: Vector2, symbol: String, part: float, color: Color) -> void:
	draw_style_box(UI.box(Color(UI.INK, 0.78), 9, 0), Rect2(at - Vector2(8, 2), Vector2(76, 26)))
	draw_string(UI.font(), at + Vector2(-3, 18), symbol, HORIZONTAL_ALIGNMENT_LEFT, 22, 17, UI.CREAM)
	draw_rect(Rect2(at + Vector2(20, 8), Vector2(42, 7)), Color(1, 1, 1, 0.15))
	draw_rect(Rect2(at + Vector2(20, 8), Vector2(42 * clampf(part, 0, 1), 7)), color if part > 0.25 else UI.RED)
