extends RefCounted
## Things to buy: vehicle paint and upgrades, clothes. Everything is kept in Game.garage and Game.outfit.

const PAINTS := [["Laal", Color(0.5, 0.03, 0.03)], ["Neela", Color(0.03, 0.13, 0.42)], ["Kesariya", Color(0.78, 0.26, 0.02)], ["Hara", Color(0.03, 0.27, 0.12)],
	["Kaala", Color(0.03, 0.03, 0.035)], ["Safed", Color(0.72, 0.72, 0.7)], ["Peela", Color(0.75, 0.52, 0.02)], ["Baingani", Color(0.22, 0.05, 0.34)]]
const CLOTHES := [["Safed kurta", Color(0.95, 0.93, 0.85)], ["Kesariya", Color(0.92, 0.45, 0.1)], ["Neela", Color(0.16, 0.34, 0.66)], ["Hara", Color(0.14, 0.46, 0.27)],
	["Laal", Color(0.7, 0.12, 0.12)], ["Kaala", Color(0.09, 0.09, 0.1)], ["Gulabi", Color(0.86, 0.4, 0.55)], ["Sona", Color(0.86, 0.66, 0.2)]]
const EXTRAS := {"chashma": ["Kaala chashma", 400], "pagdi": ["Pagdi", 600]}
const UPGRADES := {
	"engine": ["Engine", "Tez pickup aur zyada speed", "speed", 300],
	"brake": ["Brake", "Jaldi rukti hai", "stop_circle", 200],
	"tank": ["Mileage", "Petrol kam lagta hai", "local_gas_station", 200],
}
const PAINT_PRICE := 150
const CLOTH_PRICE := 200
const TOP := 3


static func fresh_garage() -> Dictionary:
	return {"bike": {"paint": 0, "paints": [0], "engine": 0, "brake": 0, "tank": 0},
		"suv": {"paint": -1, "paints": [], "engine": 0, "brake": 0, "tank": 0}}


static func fresh_outfit() -> Dictionary:
	return {"color": 0, "owned": [0], "chashma": 0, "pagdi": 0}  # extras: 0 not bought, 1 off, 2 worn


static func upgrade_price(kind: String, part: String) -> int:
	return int(UPGRADES[part][3] * [1, 2.5, 5, 0][int(Game.garage[kind][part])] * (1.6 if kind == "suv" else 1.0))


static func buy_upgrade(kind: String, part: String) -> bool:
	if int(Game.garage[kind][part]) >= TOP or not Game.spend(upgrade_price(kind, part)):
		return false
	Game.garage[kind][part] = int(Game.garage[kind][part]) + 1
	Game.bump("upgrades")
	return true


static func has(list: Array, n: int) -> bool:
	for v in list:  # numbers come back from the save file as floats
		if int(v) == n:
			return true
	return false


static func pick_paint(kind: String, n: int) -> bool:
	var g: Dictionary = Game.garage[kind]
	if not has(g.paints, n):
		if not Game.spend(PAINT_PRICE):
			return false
		g.paints.append(n)
	g.paint = n
	return true


static func pick_cloth(n: int) -> bool:
	if not has(Game.outfit.owned, n):
		if not Game.spend(CLOTH_PRICE):
			return false
		Game.outfit.owned.append(n)
		Game.bump("clothes")
	Game.outfit.color = n
	return true


static func pick_extra(id: String) -> bool:
	var now := int(Game.outfit[id])
	if now == 0:
		if not Game.spend(EXTRAS[id][1]):
			return false
		Game.bump("clothes")
	Game.outfit[id] = 1 if now == 2 else 2
	return true


static func service_price(v: Node) -> int:
	return ceili(v.damage * 2.0 + (100.0 - v.fuel) * 1.2)


static func service(v: Node) -> bool:
	if service_price(v) == 0 or not Game.spend(service_price(v)):
		return false
	v.damage = 0.0
	v.fuel = 100.0
	return true
