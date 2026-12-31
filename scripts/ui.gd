extends RefCounted
## The look of every screen: colours, fonts, icons and ready-made controls.
## The palette and the border strip are inspired by Madhubani painting.

const INK := Color("1b1220")
const PANEL := Color("2a1c33")
const RAISED := Color("3b2946")
const GOLD := Color("f7a823")
const RED := Color("c93a2b")
const GREEN := Color("4fae6a")
const BLUE := Color("3f8fd0")
const CREAM := Color("fdf3df")
const DIM := Color("b9a9bf")
const ICONS := {
	"play_arrow": "\uE037",
	"map": "\uE55B",
	"two_wheeler": "\uE9F9",
	"directions_car": "\uE531",
	"checkroom": "\uF19E",
	"emoji_events": "\uEA23",
	"settings": "\uE8B8",
	"card_giftcard": "\uE8F6",
	"lock": "\uE897",
	"star": "\uE838",
	"star_border": "\uE83A",
	"flag": "\uE153",
	"local_shipping": "\uE558",
	"shopping_basket": "\uE8CB",
	"local_taxi": "\uE559",
	"egg": "\uEACC",
	"directions_run": "\uE566",
	"pets": "\uE91D",
	"sports_cricket": "\uEA27",
	"gps_fixed": "\uE1B3",
	"quiz": "\uF04C",
	"arrow_back": "\uE5C4",
	"favorite": "\uE87D",
	"bolt": "\uEA0B",
	"local_gas_station": "\uE546",
	"build": "\uE869",
	"campaign": "\uEF49",
	"highlight": "\uE25F",
	"visibility": "\uE8F4",
	"chat": "\uE0B7",
	"arrow_upward": "\uE5D8",
	"stop_circle": "\uEF71",
	"pause": "\uE034",
	"volume_up": "\uE050",
	"palette": "\uE40A",
	"speed": "\uE9E4",
	"exit_to_app": "\uE879",
	"refresh": "\uE5D5",
	"home": "\uE88A",
	"check_circle": "\uE86C",
	"water_drop": "\uE798",
	"fullscreen": "\uE5D0",
	"storefront": "\uEA12",
	"location_on": "\uE0C8",
	"local_police": "\uEF56",
	"face": "\uE87C",
	"replay": "\uE042",
	"sports_score": "\uF06E",
}

static var _fonts := {}
static var _theme: Theme


## Baloo 2 has both Hindi and Latin letters; the icon font fills in the symbols.
static func font(weight := 600) -> Font:
	if not _fonts.has(weight):
		var base: FontFile = load("res://fonts/Baloo2.ttf")
		var symbols := FontVariation.new()
		symbols.base_font = load("res://fonts/Icons.ttf")
		symbols.baseline_offset = 0.2  # centres the icons on the words beside them
		base.fallbacks = [symbols]
		var f := FontVariation.new()
		f.base_font = base
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		f.spacing_top = -3
		f.spacing_bottom = -3
		_fonts[weight] = f
	return _fonts[weight]


static func icon(title: String) -> String:
	return ICONS[title]


static func box(color: Color, radius := 14, pad := 14, line := Color.TRANSPARENT, width := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.border_color = line
	s.set_border_width_all(width)
	return s


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 20
	t.set_color("font_color", "Label", CREAM)
	_button_style(t, "Button", RAISED, RAISED.lightened(0.12), CREAM)
	t.set_stylebox("slider", "HSlider", box(Color(1, 1, 1, 0.14), 5, 5))
	t.set_stylebox("grabber_area", "HSlider", box(GOLD, 5, 5))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(GOLD, 5, 5))
	var dot := GradientTexture2D.new()
	dot.width = 30
	dot.height = 30
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	dot.gradient = Gradient.new()
	dot.gradient.offsets = PackedFloat32Array([0.0, 0.9, 1.0])
	dot.gradient.colors = PackedColorArray([CREAM, CREAM, Color(CREAM, 0.0)])
	for state in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(state, "HSlider", dot)
	t.set_stylebox("background", "ProgressBar", box(Color(1, 1, 1, 0.13), 6, 0))
	t.set_stylebox("fill", "ProgressBar", box(GOLD, 6, 0))
	t.set_stylebox("scroll", "VScrollBar", box(Color(1, 1, 1, 0.07), 5, 5))
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(state, "VScrollBar", box(Color(CREAM, 0.4), 5, 5))
	_theme = t
	return t


static func _button_style(t: Theme, type: String, fill: Color, over: Color, ink: Color) -> void:
	t.set_stylebox("normal", type, box(fill, 14, 12))
	t.set_stylebox("hover", type, box(over, 14, 12))
	t.set_stylebox("pressed", type, box(fill.darkened(0.2), 14, 12))
	t.set_stylebox("disabled", type, box(Color(fill, 0.35), 14, 12))
	var ring := box(Color.TRANSPARENT, 14, 12, CREAM, 3)
	ring.draw_center = false
	t.set_stylebox("focus", type, ring)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(state, type, ink)
	t.set_color("font_disabled_color", type, Color(ink, 0.4))


## Recolours one button, for example the main action.
static func tint(b: Button, fill: Color, ink := CREAM) -> void:
	for state in [["normal", fill], ["hover", fill.lightened(0.14)], ["pressed", fill.darkened(0.18)], ["disabled", Color(fill, 0.35)]]:
		var s: StyleBoxFlat = box(state[1], 14, 12)
		b.add_theme_stylebox_override(state[0], s)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, ink)


static func label(parent: Node, words: String, size := 20, color := CREAM, weight := 600) -> Label:
	var l := Label.new()
	l.text = words
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


static func button(parent: Node, words: String, action: Callable, size := 21, height := 54.0) -> Button:
	var b := Button.new()
	b.text = words
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(Audio.click)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


static func panel(parent: Node, color := Color(PANEL, 0.96), radius := 18, pad := 18) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(color, radius, pad))
	parent.add_child(p)
	return p


static func column(parent: Node, gap := 10) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", gap)
	parent.add_child(c)
	return c


static func row(parent: Node, gap := 10) -> HBoxContainer:
	var c := HBoxContainer.new()
	c.add_theme_constant_override("separation", gap)
	parent.add_child(c)
	return c


static func stars(n: int) -> String:
	return ICONS.star.repeat(n) + ICONS.star_border.repeat(3 - n)


static func money(n: int) -> String:
	# Indian grouping: 1,23,456
	var s := str(n)
	if s.length() <= 3:
		return "\u20b9" + s
	var out := s.right(3)
	s = s.left(-3)
	while s.length() > 2:
		out = s.right(2) + "," + out
		s = s.left(-2)
	return "\u20b9" + s + "," + out


## Painted border: petals, dots and lines, like the edge of a Madhubani picture.
class Strip extends Control:
	func _draw() -> void:
		var w := size.x
		draw_rect(Rect2(Vector2.ZERO, size), RED)
		draw_rect(Rect2(0, 0, 2, size.y), GOLD)
		draw_rect(Rect2(w - 2, 0, 2, size.y), GOLD)
		var step := w * 1.25
		var y := step / 2.0
		while y < size.y + step:
			var c := Vector2(w / 2.0, y)
			for k in 6:
				var a := k * TAU / 6.0
				draw_circle(c + Vector2(cos(a), sin(a)) * w * 0.2, w * 0.115, CREAM)
			draw_circle(c, w * 0.1, GOLD)
			for s in [-1, 1]:
				var x: float = w / 2.0 + s * w * 0.42
				draw_colored_polygon(PackedVector2Array([Vector2(x, y + step * 0.36), Vector2(x - s * w * 0.26, y + step * 0.5), Vector2(x, y + step * 0.64)]), GOLD)
			y += step
