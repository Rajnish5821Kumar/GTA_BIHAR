extends Node3D
## Creates the world, player, vehicles, mission and HUD, and runs the day/night cycle.

const World = preload("res://scripts/world.gd")
const Human = preload("res://scripts/human.gd")
const Player = preload("res://scripts/player.gd")
const Vehicle = preload("res://scripts/vehicle.gd")
const CameraRig = preload("res://scripts/camera_rig.gd")
const Mission = preload("res://scripts/mission.gd")
const Hud = preload("res://scripts/hud.gd")
const Traffic = preload("res://scripts/traffic.gd")
const People = preload("res://scripts/people.gd")
const Business = preload("res://scripts/business.gd")
const Chatter = preload("res://scripts/chatter.gd")
const Ambience = preload("res://scripts/ambience.gd")
const Levels = preload("res://scripts/levels.gd")
const Shop = preload("res://scripts/shop.gd")
const Kit = preload("res://scripts/kit.gd")
const Awards = preload("res://scripts/awards.gd")
const Weather = preload("res://scripts/weather.gd")
const DAY_SECONDS := 1200.0
const PLACES := [  # name, where an auto drops you, icon
	["Hamar Ghar", Vector3(-20, 0, -8), "home"], ["Sudhir Dairy", Vector3(-74, 0, -5.5), "storefront"],
	["Petrol Pump", Vector3(341, 0, 8), "local_gas_station"], ["Gupta Ji Chai", Vector3(770, 0, -7), "storefront"],
	["Bada Maidan", Vector3(865, 0, 10), "location_on"], ["Railway Station", Vector3(955, 0, -14), "location_on"],
	["Golghar", Vector3(775, 0, 101), "location_on"], ["Ganga Ghat", Vector3(820, 0, 216), "water_drop"],
]

var hour := 8.0
var world: Node3D
var player: CharacterBody3D
var bike: CharacterBody3D
var suv: CharacterBody3D
var rig: Node3D
var mission: Node3D
var hud: CanvasLayer
var traffic: Node3D
var people: Node3D
var business: Node3D
var chatter: Node
var ambience: Node3D
var levels: Node3D
var weather: Node3D
var awards: Node
var _sun: DirectionalLight3D
var _env: Environment
var _sky: ProceduralSkyMaterial
var _sky_in := 0.0
var _fuel_bill := 0.0
var _refuelling := false
var _save_in := 20.0


func _ready() -> void:
	Audio.hush()
	_lighting()
	world = World.new()
	add_child(world)
	player = Player.new()
	player.position = World.HOME + Vector3(0, 0.1, 0)
	add_child(player)
	bike = _vehicle("bike", World.BIKE_SPOT, -PI / 2)
	suv = _vehicle("suv", Vector3(796, 0.1, -8.5), -PI / 2)
	var chacha := Human.new()
	chacha.shirt = Color(0.8, 0.62, 0.36)
	chacha.trousers = Color(0.95, 0.95, 0.92)
	chacha.position = World.CHACHA
	chacha.rotation.y = PI / 2
	add_child(chacha)
	Kit.text(chacha, "Ramesh Chacha", Vector3(0, 2.25, 0), 36, Color(1, 0.9, 0.5), 0.0, true)
	rig = CameraRig.new()
	rig.player = player
	rig.yaw = -PI / 2
	add_child(rig)
	mission = Mission.new()
	mission.player = player
	mission.bike = bike
	mission.chacha = chacha
	mission.world = world
	add_child(mission)
	traffic = Traffic.new()
	traffic.player = player
	add_child(traffic)
	people = People.new()
	people.player = player
	add_child(people)
	chatter = Chatter.new()
	chatter.player = player
	chatter.people = people
	add_child(chatter)
	ambience = Ambience.new()
	ambience.player = player
	ambience.main = self
	add_child(ambience)
	business = Business.new()
	business.player = player
	add_child(business)
	levels = Levels.new()
	levels.main = self
	levels.player = player
	add_child(levels)
	weather = Weather.new()
	weather.main = self
	add_child(weather)
	awards = Awards.new()
	add_child(awards)
	Game.load_quality()
	hud = Hud.new()
	hud.business = business
	hud.main = self
	hud.world = world
	hud.player = player
	hud.rig = rig
	hud.mission = mission
	hud.levels = levels
	add_child(hud)
	Game.player_down.connect(_respawn)
	Game.save_wanted.connect(save_game)
	_update_sky()


func _vehicle(kind: String, pos: Vector3, yaw: float) -> CharacterBody3D:
	var v := Vehicle.new()
	v.kind = kind
	v.position = pos
	v.rotation.y = yaw
	add_child(v)
	return v


func _lighting() -> void:
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 90.0
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.add_to_group("sun")
	add_child(_sun)
	_sky = ProceduralSkyMaterial.new()
	_sky.sky_cover = Kit.tex("clouds")
	var sky := Sky.new()
	sky.sky_material = _sky
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.adjustment_enabled = true
	_env.adjustment_contrast = 1.06
	_env.adjustment_saturation = 1.02
	_env.fog_enabled = true
	_env.fog_density = 0.0012
	_env.fog_sky_affect = 0.0
	var node := WorldEnvironment.new()
	node.environment = _env
	add_child(node)


func _update_sky() -> void:
	var angle := (hour - 6.0) / 12.0 * PI  # 0 at sunrise, PI at sunset
	var height := sin(angle)
	var day := smoothstep(-0.12, 0.3, height)
	var dusk := clampf(1.0 - absf(height) * 3.0, 0.0, 1.0)
	_sun.rotation = Vector3(-clampf(angle, 0.12, PI - 0.12), 0.6, 0)
	_sun.light_energy = 0.86 * day
	_sun.visible = day > 0.01
	_sun.light_color = Color(1, 0.96, 0.88).lerp(Color(1, 0.6, 0.35), dusk)
	var horizon := Color(0.05, 0.06, 0.12).lerp(Color(0.75, 0.82, 0.88), day).lerp(Color(0.95, 0.55, 0.35), dusk * 0.6)
	_sky.sky_top_color = Color(0.02, 0.03, 0.09).lerp(Color(0.25, 0.48, 0.8), day)
	_sky.sky_horizon_color = horizon
	_sky.sky_cover_modulate = Color(0.12, 0.12, 0.17).lerp(Color(0.95, 0.96, 1.0), day).lerp(Color(1.0, 0.6, 0.45), dusk * 0.7)
	_sky.ground_horizon_color = horizon
	_sky.ground_bottom_color = horizon.darkened(0.3)
	var wet: float = weather.wet
	if wet > 0.0:  # low grey cloud while it rains
		var grey := Color(0.36, 0.4, 0.45) * lerpf(0.12, 1.0, day)
		horizon = horizon.lerp(grey.lightened(0.15), wet * 0.85)
		_sky.sky_top_color = _sky.sky_top_color.lerp(grey, wet * 0.85)
		_sky.sky_horizon_color = horizon
		_sky.ground_horizon_color = horizon
		_sky.sky_cover_modulate = _sky.sky_cover_modulate.lerp(grey, wet * 0.8)
		_sun.light_energy *= 1.0 - 0.7 * wet
	_env.fog_density = 0.0012 + 0.003 * wet
	_env.fog_light_color = horizon
	_env.ambient_light_color = Color(0.35, 0.42, 0.7).lerp(Color(0.8, 0.84, 0.9), day)
	_env.ambient_light_energy = lerpf(0.4, 0.42, day)
	var walls: Array = world.facades + (levels.arena.facades if levels.arena else [])
	for m in walls:  # some windows glow after dark
		m.emission_energy_multiplier = 0.9 * (1.0 - day)
	for l in world.night_lights:
		l.visible = day < 0.4


func refresh_sky() -> void:
	_sky_in = 1.0
	_update_sky()


func _process(delta: float) -> void:
	var before := int(hour)
	hour = fposmod(hour + delta * 24.0 / DAY_SECONDS, 24.0)
	if int(hour) != before:
		business.pay_hour()
	_save_in -= delta
	if _save_in <= 0.0:
		save_game()
	_sky_in -= delta
	if _sky_in <= 0.0:  # the sky is costly to redraw, so once a second is enough
		_sky_in = 1.0
		_update_sky()
	hud.clock = "%02d:%02d" % [int(hour), int(fmod(hour, 1.0) * 60.0)]


func _physics_process(delta: float) -> void:
	Game.health = minf(100.0, Game.health + 0.8 * delta) if Game.health > 0.0 else 0.0
	var v: CharacterBody3D = player.vehicle
	var was_refuelling := _refuelling
	_refuelling = false
	if v and v.fuel < (100.0 if was_refuelling else 99.0) and v.velocity.length() < 1.0 \
			and v.global_position.distance_to(World.PUMP) < 9.0 and Game.money > 0:
		_refuelling = true
		var litres := minf(20.0 * delta, 100.0 - v.fuel)
		v.fuel += litres
		if business.level("pump") == 0:  # free at your own pump
			_fuel_bill += litres
		if _fuel_bill >= 1.0:
			Game.add_money(-int(_fuel_bill))
			_fuel_bill = fmod(_fuel_bill, 1.0)
		Game.say("तेल भरा जा रहा है...  (Refuelling, Rs 1 per %)", 1.0, "" if was_refuelling else "refuel")


func _unhandled_input(event: InputEvent) -> void:
	if levels.active and not event.is_action("vehicle") and not event.is_action("lights"):
		return  # levels read their own buttons
	if event.is_action_pressed("vehicle"):
		player.toggle_vehicle()
	elif event.is_action_pressed("interact"):
		if mission.can_talk():
			mission.talk()
		else:
			business.interact()
	elif event.is_action_pressed("lights") and player.vehicle:
		player.vehicle.toggle_lights()


func _respawn() -> void:
	if levels.active:
		levels.fail()
		return
	mission.fail("Doodh gir gaya!  (The milk was lost!)", "milk_lost")
	if player.vehicle:
		player.vehicle.velocity = Vector3.ZERO
		player.toggle_vehicle()
	# Bring the bike home too, so the mission can always be retried.
	bike.park_at(World.BIKE_SPOT, -PI / 2)
	bike.damage = 0.0
	player.global_position = World.HOME + Vector3(0, 0.1, 0)
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	var bill := mini(50, Game.money)
	Game.add_money(-bill)
	Game.health = 100.0
	Game.say("आप घायल हो गए थे। Doctor ka kharcha: Rs %d\n(You were injured and treated at home.)" % bill, 5.0, "injured")


func fare(to: Vector3) -> int:
	var gap := player.global_position.distance_to(to)
	return 0 if gap < 12.0 else 10 + int(gap * 0.05)


## An auto-rickshaw ride: pay, arrive on foot, half an hour later.
func travel(place: Array) -> bool:
	if levels.active or fare(place[1]) == 0 or not Game.spend(fare(place[1])):
		return false
	if player.vehicle:
		player.vehicle.velocity = Vector3.ZERO
		player.toggle_vehicle()
	player.global_position = place[1] + Vector3(0, 0.1, 0)
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	var before := int(hour)
	hour = fposmod(hour + 0.5, 24.0)
	if int(hour) != before:
		business.pay_hour()
	return true


func apply_looks() -> void:
	for v in [bike, suv, levels.ride]:
		if v:
			v.apply_garage()
	player.wear()


func new_game() -> void:
	Game.reset()
	hour = 8.0
	mission.completed = 0
	mission.step = mission.Step.TALK
	bike.cargo.visible = false
	bike.park_at(World.BIKE_SPOT, -PI / 2)
	suv.park_at(Vector3(796, 0.1, -8.5), -PI / 2)
	for v in [bike, suv]:
		v.fuel = 100.0
		v.damage = 0.0
	player.global_position = World.HOME + Vector3(0, 0.1, 0)
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	apply_looks()
	business.refresh()
	refresh_sky()


func save_game(force := false) -> void:
	_save_in = 20.0
	if not (hud.started or force) or (Game.health <= 0.0 and not levels.active):
		return
	var spot: Vector3 = player.exit_spot(player.vehicle) if player.vehicle else player.global_position
	if levels.active:  # save the place and time from before the level
		spot = levels.home
	var data := {
		"districts": Game.districts, "garage": Game.garage, "outfit": Game.outfit,
		"stats": Game.stats, "awards": Game.awards, "gift_day": Game.gift_day,
		"version": 1, "money": Game.money, "health": 100.0 if levels.active else Game.health,
		"hour": levels.home_hour if levels.active else hour,
		"owned": Game.owned, "missions": mission.completed, "player": [spot.x, spot.y, spot.z],
	}
	for v in [bike, suv]:
		var p: Vector3 = v.global_position
		data[v.kind] = [p.x, p.y, p.z, v.rotation.y, v.fuel, v.damage]
	if not Game.write_save(data):
		push_warning("Could not write the save file")


func load_game() -> void:
	var data := Game.read_save()
	if data.is_empty():
		return
	Game.money = int(data.money)
	Game.health = data.health
	Game.owned = {}
	for id in data.owned:
		if Business.LIST.has(id):
			Game.owned[id] = clampi(int(data.owned[id]), 0, Business.MAX_LEVEL)
	Game.districts = data.get("districts", {})
	Game.garage = Shop.fresh_garage()  # saves from older versions have none of these
	Game.garage.merge(data.get("garage", {}), true)
	Game.outfit = Shop.fresh_outfit()
	Game.outfit.merge(data.get("outfit", {}), true)
	Game.stats = data.get("stats", {"missions": float(data.missions)})
	Game.awards = data.get("awards", {})
	Game.gift_day = data.get("gift_day", "")
	apply_looks()
	hour = data.hour
	mission.completed = int(data.missions)
	mission.step = mission.Step.DONE if mission.completed > 0 else mission.Step.TALK
	player.global_position = Vector3(data.player[0], maxf(0.1, data.player[1]), data.player[2])
	player.reset_physics_interpolation()
	for v in [bike, suv]:
		var s: Array = data[v.kind]
		v.park_at(Vector3(s[0], maxf(0.1, s[1]), s[2]), s[3])
		v.fuel = s[4]
		v.damage = s[5]
	business.refresh()
	Game.add_money(0)
