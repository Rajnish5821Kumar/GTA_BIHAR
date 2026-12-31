extends Node3D
## Businesses and property: buy, upgrade to level 3, and earn income every game hour.

const Kit = preload("res://scripts/kit.gd")
const REACH := 3.5
const MAX_LEVEL := 3
const LIST := {
	"chai": {"title": "Chai Dukan", "price": 500, "income": 30, "at": Vector3(28, 0, -7)},
	"dairy": {"title": "Sudhir Dairy", "price": 1500, "income": 100, "at": Vector3(-75, 0, -7)},
	"flat": {"title": "Patna Flat (kiraya)", "price": 3000, "income": 220, "at": Vector3(757, 0, -10)},
	"pump": {"title": "Petrol Pump", "price": 8000, "income": 650, "at": Vector3(341, 0, 10)},
}

var player: CharacterBody3D
var _signs := {}
var _asked := ""
var _asked_at := 0


func _ready() -> void:
	for id in LIST:
		var spot := Node3D.new()
		spot.position = LIST[id].at
		add_child(spot)
		var ring := Kit.cyl(spot, 1.1, 1.1, 0.12, Vector3(0, 0.12, 0), Kit.mat(Color(0.2, 0.9, 0.4, 0.45), 1.0, 0.0, 0.6))
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_signs[id] = Kit.text(spot, "", Vector3(0, 2.4, 0), 32, Color(0.6, 1, 0.65), 0.0, true)
	refresh()


func level(id: String) -> int:
	return int(Game.owned.get(id, 0))


func next_price(id: String) -> int:
	return LIST[id].price * maxi(1, level(id))


func hourly_income() -> int:
	var total := 0
	for id in LIST:
		total += LIST[id].income * level(id)
	return total


func nearby() -> String:
	if player.vehicle:
		return ""
	for id in LIST:
		if player.global_position.distance_to(LIST[id].at) < REACH:
			return id
	return ""


func prompt() -> String:
	var id := nearby()
	if id == "":
		return ""
	var b: Dictionary = LIST[id]
	if level(id) == 0:
		return "[E] %s kharido - Rs %d  (Rs %d / ghanta)" % [b.title, b.price, b.income]
	if level(id) < MAX_LEVEL:
		return "[E] %s ko Level %d karo - Rs %d  (Rs %d / ghanta)" % [b.title, level(id) + 1, next_price(id), b.income * (level(id) + 1)]
	return "%s - Level %d (max)" % [b.title, MAX_LEVEL]


## The first press asks, a second press within 6 seconds pays.
func interact() -> void:
	var id := nearby()
	if id == "" or level(id) >= MAX_LEVEL:
		return
	var price := next_price(id)
	if Game.money < price:
		_asked = ""
		Game.say("पैसा कम है बबुआ! Rs %d aur chaahiye.\n(Not enough money.)" % (price - Game.money), 4.0, "no_money")
		return
	if _asked != id or Time.get_ticks_msec() - _asked_at > 6000:
		_asked = id
		_asked_at = Time.get_ticks_msec()
		Game.say("%s ke liye Rs %d? Pakka karne ke liye phir dabao.\n(Press again to confirm.)" % [LIST[id].title, price], 6.0, "confirm")
		return
	_asked = ""
	var is_new := level(id) == 0
	Game.add_money(-price)
	Game.owned[id] = level(id) + 1
	refresh()
	if is_new:
		Game.say("बधाई हो! अब %s तोहार हो गइल।\n(It's yours! It earns Rs %d every game hour.)" % [LIST[id].title, LIST[id].income], 6.0, "bought")
	else:
		Game.say("%s ab Level %d!\n(Upgraded. Income is now Rs %d per game hour.)" % [LIST[id].title, level(id), LIST[id].income * level(id)], 6.0, "upgraded")
	Game.save_wanted.emit()


func pay_hour() -> void:
	if hourly_income() > 0:
		Game.add_money(hourly_income())


func refresh() -> void:
	for id in LIST:
		var l := level(id)
		_signs[id].text = "%s\n%s" % [LIST[id].title, "BIKAU HAI  Rs %d" % LIST[id].price if l == 0 else "AAPKA  Level %d" % l]
		_signs[id].modulate = Color(0.6, 1, 0.65) if l == 0 else Color(1, 0.85, 0.35)
