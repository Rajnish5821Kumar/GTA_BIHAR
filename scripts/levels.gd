extends Node3D
## Runs the 38 district levels. Each one loads its own small map far from the main world,
## plays one of ten kinds of game there, then puts everything back as it was.

const Districts = preload("res://scripts/districts.gd")
const Arena = preload("res://scripts/arena.gd")
const Human = preload("res://scripts/human.gd")
const Buffalo = preload("res://scripts/buffalo.gd")
const Kit = preload("res://scripts/kit.gd")
const Models = preload("res://scripts/models.gd")
const ORIGIN := Vector3(0, 0, 2600)
const OPEN_AHEAD := 5  # this many unbeaten districts are open at any time
const RULES := {
	"race": "हर पीले घेरे से निकलो!\n(Ride through every yellow ring before time runs out.)",
	"delivery": "सामान उठाओ और घर-घर पहुँचाओ!\n(Stop in the ring to load, then stop at every house.)",
	"fragile": "संभल के! टक्कर लगी तो सब टूट जाएगा!\n(Deliver everything without hitting anything.)",
	"taxi": "सवारी बैठाओ और उतार दो!\n(Stop to pick up each passenger, then drop them off.)",
	"collect": "दौड़ के सब जमा करो!\n(Run and collect everything before time runs out.)",
	"chase": "चोर को पकड़ो!\n(Stay close behind the thief until the bar is full.)",
	"bull": "भागो! भैंसा पीछे पड़ा है!\n(Run! Dodge the charging buffalo until time is up.)",
	"cricket": "गेंद पास आते ही बल्ला घुमाओ!\n(Press %s when the ball reaches you.)",
	"target": "सारी मटकी फोड़ दो!\n(Aim at the pots and press %s to throw.)",
	"quiz": "सही जवाब वाले घेरे में खड़े हो जाओ!\n(Stand in the ring with the right answer.)",
}

signal finished(won: bool, stars: int, reward: int)

var main: Node3D
var player: CharacterBody3D
var active := false
var over := false  # finished, waiting for the result page
var index := 0
var info := {}
var arena: Node3D
var ride: CharacterBody3D
var time_left := 0.0
var limit := 0.0
var score := 0
var goal := 0
var home := Vector3.ZERO  # where the player was before the level
var home_hour := 8.0
var _task := ""
var _target := Vector3.ZERO
var _marker: Node3D
var _stops: Array[Dictionary] = []
var _things: Array[Node3D] = []
var _hold := 0.0
var _at := 0.0
var _phase := 0
var _clock := 0.0
var _actor: Node3D  # thief, buffalo or bowler
var _ball: Node3D
var _bat: Node3D
var _swing := 0.0
var _shots := 0
var _wickets := 0
var _ball_time := 1.0
var _hit_dir := Vector3.ZERO
var _ask: Array = []
var _options: Array[String] = []
var _was_first := false
var _welcome := false


static func stars(i: int) -> int:
	return clampi(int(Game.districts.get(Districts.LIST[i][0], 0)), 0, 3)


static func won_count() -> int:
	var n := 0
	for i in Districts.LIST.size():
		n += int(stars(i) > 0)
	return n


static func star_total() -> int:
	var n := 0
	for i in Districts.LIST.size():
		n += stars(i)
	return n


static func is_open(i: int) -> bool:
	return stars(i) > 0 or i < won_count() + OPEN_AHEAD


# --- Entering and leaving ---------------------------------------------------

func begin(i: int) -> void:
	if active:
		stop()
	index = i
	info = Districts.info(i)
	home = player.exit_spot(player.vehicle) if player.vehicle else player.global_position
	home_hour = main.hour
	_leave_vehicle()
	_world_on(false)
	arena = Arena.new()
	arena.info = info
	arena.index = i
	arena.position = ORIGIN
	add_child(arena)
	active = true
	over = false
	Game.health = 100.0
	Game.stamina = 100.0
	main.hour = info.hour
	main.refresh_sky()
	time_left = 0.0
	score = 0
	goal = 0
	_phase = 0
	_clock = 0.0
	_hold = 0.0
	_at = 0.0
	_shots = 0
	_wickets = 0
	_swing = 0.0
	_was_first = main.rig.first_person
	_marker = Node3D.new()
	arena.add_child(_marker)
	var glow := Kit.mat(Color(1.0, 0.8, 0.1, 0.35), 1.0, 0.0, 0.8)
	Kit.cyl(_marker, 4.0, 4.0, 3.0, Vector3(0, 1.5, 0), glow).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.visible = false
	if info.vehicle != "":
		_mount(info.vehicle)
	else:
		_stand(arena.field(40.0), Vector3.ZERO)
	call("_setup_" + info.game)
	Game.set_quality(Game.quality, false)  # new grass follows the graphics setting
	limit = time_left
	_welcome = true
	Game.say("%s जिला में आपका स्वागत है!\n(Welcome to %s)" % [info.hindi, info.name], 4.0, "d_" + info.id)


func stop() -> void:
	if not active:
		return
	active = false
	over = false
	Audio.hush()
	_leave_vehicle()
	player.set_physics_process(true)
	main.rig.first_person = _was_first
	if _bat:
		_bat.queue_free()
		_bat = null
	if ride:
		ride.remove_from_group("vehicles")
		ride.queue_free()
		ride = null
	arena.queue_free()
	arena = null
	_stops.clear()
	_things.clear()
	_actor = null
	_ball = null
	_world_on(true)
	Game.health = 100.0
	main.hour = home_hour
	main.refresh_sky()
	player.global_position = home
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()


func _leave_vehicle() -> void:
	if player.vehicle:
		player.vehicle.velocity = Vector3.ZERO
		player.toggle_vehicle()


## The big map sleeps while a level runs, which keeps phones fast.
func _world_on(on: bool) -> void:
	main.world.visible = on
	for node: Node in [main.traffic, main.people, main.business, main.mission, main.chatter]:
		node.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
		if node is Node3D:
			node.visible = on


func _mount(kind: String) -> void:
	var at: Array = arena.along(0.0)
	var yaw: float = atan2(-at[1].x, -at[1].y)
	ride = main._vehicle(kind, ORIGIN + Vector3(at[0].x, 0.1, at[0].y), yaw)
	main.rig._arm.add_excluded_object(ride.get_rid())
	ride.reset_physics_interpolation()
	player.global_position = ride.global_position + Vector3(0, 0, 1.5)
	player.toggle_vehicle()
	main.rig.yaw = yaw
	main.rig.pitch = -0.2
	if info.hour > 17.0 or info.hour < 6.5:
		ride.toggle_lights()


func _stand(spot: Vector3, look_at_spot: Vector3) -> void:
	player.global_position = ORIGIN + spot + Vector3(0, 0.1, 0)
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	var to := look_at_spot - spot
	main.rig.yaw = atan2(-to.x, -to.z)
	main.rig.pitch = -0.15
	player.body.rotation.y = main.rig.yaw


func objective() -> String:
	var clock := "   %d s" % ceili(maxf(0.0, time_left)) if limit > 0.0 else ""
	return "%d. %s - %s%s\n%s" % [index + 1, info.name, Districts.KINDS[info.game], clock, _task]


func target() -> Vector3:
	return ORIGIN + _target


func act_name() -> String:
	return "TALK" if DisplayServer.is_touchscreen_available() else "E"


# --- Every frame ------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not active or over:
		return
	if _welcome and not Audio.is_speaking():  # rules follow the welcome, never on top of it
		_welcome = false
		var rule: String = RULES[info.game]
		Game.say(rule % act_name() if "%s" in rule else rule, 5.0, "lv_" + info.game)
	if limit > 0.0:
		time_left -= delta
	call("_run_" + info.game, delta)
	if active and not over and limit > 0.0 and time_left <= 0.0 and info.game != "bull":
		_end(false)


func _end(won: bool, got := 0) -> void:
	if over:
		return
	over = true
	_welcome = false
	_marker.visible = false
	var reward := 0
	if won:
		if got == 0:  # by time left
			var spare := time_left / maxf(limit, 0.01)
			got = 3 if spare > 0.42 else (2 if spare > 0.2 else 1)
		var better := maxi(0, got - stars(index))
		reward = 30 + better * (60 + index * 6)
		Game.districts[info.id] = maxi(got, stars(index))
		Game.add_money(reward)
		if info.game == "chase":
			Game.bump("thieves")
		var all_done := won_count() == Districts.LIST.size() and better > 0
		Game.say("शाबाश बबुआ! %s जीत लिए!   +Rs %d\n(%s complete!)" % [info.hindi, reward, info.name], 4.0, "lv_final" if all_done else "lv_win")
	else:
		Game.say("कोई बात नहीं बबुआ, फिर से कोशिश करो!\n(Try again!)", 4.0, "lv_lose")
	_sound("win" if won else "lose")
	Game.save_wanted.emit()
	var level := arena
	await get_tree().create_timer(3.0, false).timeout
	if active and over and arena == level:
		finished.emit(won, got, reward)


func fail() -> void:
	_end(false)


func _sound(title: String, at := Vector3.INF) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = Audio.sfx(title)
	p.bus = "Voice" if title in ["win", "lose"] else "Vehicle"
	p.volume_db = -6.0
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


func _on_road(distance: float, aside := 0.0) -> Vector3:
	var at: Array = arena.along(distance)
	var p: Vector2 = at[0] + at[0].normalized() * aside
	return Vector3(p.x, 0, p.y)


# --- Road games: race, delivery, careful drive, taxi --------------------------

func _add_stop(distance: float, halt: bool, words: String) -> void:
	_stops.append({"d": distance, "at": _on_road(distance), "halt": halt, "words": words})


func _begin_route(pace: float) -> void:
	goal = _stops.size()
	var halts := 0
	for s in _stops:
		halts += int(s.halt)
	time_left = _stops[-1].d / pace + halts * 6.0 + 8.0
	_marker.visible = true


func _setup_race() -> void:
	var laps := 1.0 if info.hard < 0.35 else (1.5 if info.hard < 0.9 else 2.0)
	var gap := 62.0
	var d := gap
	while d < arena.length * laps:
		_add_stop(d, false, "")
		d += gap
	_begin_route(lerpf(9.5, 13.0, info.hard) + (1.0 if info.vehicle == "suv" else 0.0))


func _setup_delivery() -> void:
	_add_stop(45.0, true, "%s load karo" % info.item)
	var homes := 3 + int(info.hard * 2.9)
	for k in homes:
		_add_stop(45.0 + (k + 1) * (arena.length * 0.85 / homes), true, "%s pahunchao, ghar %d / %d" % [info.item, k + 1, homes])
	_begin_route(lerpf(8.5, 11.5, info.hard))


func _setup_fragile() -> void:
	_setup_delivery()
	time_left *= 1.25


func _setup_taxi() -> void:
	var trips := 2 + int(info.hard * 2.0)
	var gap: float = arena.length * 1.1 / (trips * 2)
	for k in trips:
		_add_stop(40.0 + gap * k * 2, true, "Sawari %d / %d ko baithao" % [k + 1, trips])
		_add_stop(40.0 + gap * (k * 2 + 1), true, "Sawari %d ko yahan utaro" % (k + 1))
		var h := Human.new()
		h.shirt = Color.from_hsv(fposmod(k * 0.37 + index * 0.1, 1.0), 0.6, 0.7)
		h.female = k % 2 == 1
		h.position = _on_road(40.0 + gap * k * 2, 6.0)
		h.rotation.y = atan2(h.position.x, h.position.z)
		arena.add_child(h)
		_things.append(h)
	_begin_route(lerpf(8.5, 11.0, info.hard))


func _run_race(delta: float) -> void:
	_run_route(delta, 7.5)


func _run_delivery(delta: float) -> void:
	_run_route(delta, 6.0)


func _run_taxi(delta: float) -> void:
	_run_route(delta, 6.0)


func _run_fragile(delta: float) -> void:
	_run_route(delta, 6.0)
	if active and not over and ride.damage > lerpf(45.0, 28.0, info.hard):
		_end(false)


func _run_route(_delta: float, reach: float) -> void:
	var stop: Dictionary = _stops[score]
	_target = stop.at
	_marker.position = stop.at
	_task = stop.words if stop.halt else "Ghera %d / %d" % [score + 1, goal]
	if info.game == "fragile":
		_task += "   Toot-phoot %d%%" % ride.damage
	if player.vehicle != ride:
		_task = "Gaadi mein baitho  (Get back in)"
		return
	if ride.global_position.distance_to(ORIGIN + stop.at) > reach or (stop.halt and ride.velocity.length() > 2.5):
		return
	if info.game == "taxi":
		var who := _things[score / 2]
		who.visible = score % 2 == 1  # hidden while riding, back at the drop
		if who.visible:
			who.position = _on_road(stop.d, 6.0)
	elif stop.halt and ride.cargo:
		ride.cargo.visible = score < goal - 2
	score += 1
	_sound("gate")
	if score == goal:
		var got := 0
		if info.game == "fragile":
			got = 3 if ride.damage < 6.0 else (2 if ride.damage < 18.0 else 1)
		_end(true, got)


# --- Collect ------------------------------------------------------------------

func _setup_collect() -> void:
	goal = 10 + int(info.hard * 6.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 55 + index
	var color: Color = {"litchi": Color(0.75, 0.1, 0.15), "makhana": Color(0.95, 0.92, 0.85), "machhli (fish)": Color(0.55, 0.62, 0.7), "chai patti": Color(0.25, 0.55, 0.15)}.get(info.item, Color(0.95, 0.6, 0.1))
	var tries := 0
	while _things.size() < goal and tries < 900:
		tries += 1
		var p: Vector3 = arena.field(rng.randf_range(26, 64), rng.randf_range(-42, 42))
		var close := false
		for t in _things:
			close = close or t.position.distance_to(p) < 7.0
		if close or not arena.is_free(p) or arena.near_tree(p):
			continue
		var thing := Node3D.new()
		thing.position = p
		arena.add_child(thing)
		Kit.cyl(thing, 0.42, 0.3, 0.3, Vector3(0, 0.7, 0), Kit.mat(Color(0.5, 0.33, 0.16)))  # basket
		for k in 7:
			var a := k * TAU / 6.0
			Kit.ball(thing, 0.15, Vector3(cos(a) * 0.22, 0.92, sin(a) * 0.22) if k < 6 else Vector3(0, 1.02, 0), Kit.mat(color, 0.5, 0.0, 0.15))
		Kit.cyl(thing, 0.9, 0.9, 0.06, Vector3(0, 0.1, 0), Kit.mat(Color(1.0, 0.8, 0.1, 0.4), 1.0, 0.0, 0.8))
		Kit.merge(thing)
		_things.append(thing)
	goal = _things.size()
	# Time from a sensible walk between them, nearest first.
	var at: Vector3 = arena.field(40.0)
	var rest := _things.duplicate()
	var total := 0.0
	while not rest.is_empty():
		var next := _nearest(rest, at)
		total += next.position.distance_to(at)
		at = next.position
		rest.erase(next)
	time_left = total / lerpf(2.7, 3.5, info.hard) + 10.0


func _nearest(list: Array, at: Vector3) -> Node3D:
	var best: Node3D = list[0]
	for t in list:
		if t.position.distance_to(at) < best.position.distance_to(at):
			best = t
	return best


func _run_collect(delta: float) -> void:
	_clock += delta
	var here := player.global_position - ORIGIN
	for t: Node3D in _things.duplicate():
		t.rotation.y += delta * 1.5
		if t.position.distance_to(here) < 1.7:
			_things.erase(t)
			t.queue_free()
			score += 1
			_sound("pick")
	_task = "%s jama karo  %d / %d" % [info.item, score, goal]
	if _things.is_empty():
		_end(true)
	else:
		_target = _nearest(_things, here).position


# --- Chase ----------------------------------------------------------------------

func _setup_chase() -> void:
	_actor = Node3D.new()
	arena.add_child(_actor)
	var tail := Kit.mat(Color(0.5, 0.03, 0.03), 0.2, 0.1, 0.4)
	Models.car(_actor, 4.0, 1.7, 1.5, Models.paint(Color(0.05, 0.05, 0.06)), tail)
	for x in [-0.75, 0.75]:
		for z in [-1.24, 1.24]:
			Models.wheel(_actor, Vector3(x, 0.27, z), 0.31, 0.2)
	Kit.merge(_actor)
	Kit.text(_actor, "CHOR", Vector3(0, 2.5, 0), 64, Color(1, 0.3, 0.2), 0.0, true)
	Audio.emitter(_actor, Audio.sfx("car_run", true), "Vehicle", 60.0).play()
	_at = 50.0
	time_left = lerpf(80.0, 65.0, info.hard)
	_run_chase(0.0)


func _run_chase(delta: float) -> void:
	_clock += delta
	# Quick on the straights, slower now and then, so a good rider always catches up.
	_at += delta * (lerpf(11.0, 14.5, info.hard) + sin(_clock * 0.55) * 2.5)
	var at: Array = arena.along(_at)
	var side := Vector2(-at[1].y, at[1].x) * sin(_clock * 0.8) * 1.6
	_actor.position = Vector3(at[0].x + side.x, 0.08, at[0].y + side.y)
	_actor.rotation.y = lerp_angle(_actor.rotation.y, atan2(-at[1].x, -at[1].y), 1.0 if delta == 0.0 else 1.0 - exp(-7.0 * delta))
	_target = _actor.position
	var gap := player.global_position.distance_to(_actor.global_position)
	_hold = clampf(_hold + (delta if gap < 11.0 else -delta * 0.35), 0.0, 8.0)
	_task = "Chor ke paas raho  %d%%" % (_hold * 12.5)
	if _hold >= 8.0:
		_actor.position.y = 0.08
		_end(true)


# --- Buffalo run ------------------------------------------------------------------

func _setup_bull() -> void:
	_actor = Node3D.new()
	_actor.add_child(Buffalo.new())
	_actor.position = arena.field(58.0, 6.0)
	arena.add_child(_actor)
	Kit.text(_actor, "BHAINSA", Vector3(0, 2.6, 0), 48, Color(1, 0.4, 0.3), 0.0, true)
	time_left = lerpf(35.0, 45.0, info.hard)
	_phase = 0
	_clock = 0.0


func _run_bull(delta: float) -> void:
	_clock += delta
	var to := player.global_position - _actor.global_position
	to.y = 0.0
	var top := lerpf(5.5, 6.2, info.hard)
	# Charges for four seconds, then stops to breathe. It turns slowly, so sidestep it.
	var charging := _clock > 2.0 and fmod(_clock, 6.0) < 4.2
	_hold = move_toward(_hold, top if charging else 0.6, delta * 5.0)
	var want := atan2(-to.x, -to.z)
	_actor.rotation.y = rotate_toward(_actor.rotation.y, want, delta * (1.15 if charging else 2.6))
	var step := -_actor.global_basis.z * _hold * delta
	var next := _actor.position + step
	if Vector2(next.x, next.z).length() > 20.0:  # never through the landmark
		_actor.position = next
	_actor.position.y = absf(sin(_clock * 9.0)) * 0.09 * _hold / top
	_target = _actor.position
	_task = "Bhainse se bacho!   Sehat %d%%" % Game.health
	if to.length() < 1.7 and _swing <= 0.0:
		_swing = 1.6  # short mercy time after a hit
		Game.hurt(20.0)
		player.velocity = -_actor.global_basis.z * 9.0 + Vector3(0, 4.0, 0)
		_sound("bat")
	_swing -= delta
	if active and not over and time_left <= 0.0:
		_end(true, 3 if Game.health > 85.0 else (2 if Game.health > 45.0 else 1))


# --- Cricket -----------------------------------------------------------------------

func _setup_cricket() -> void:
	var crease: Vector3 = arena.field(46.0)
	var far: Vector3 = arena.field(27.0)
	_stand(crease, far)
	player.set_physics_process(false)
	player.body.animate(0.0, true, 0.016)
	var line := atan2(crease.x - far.x, crease.z - far.z)
	var pitch := PlaneMesh.new()
	pitch.size = Vector2(3.2, 23)
	Kit.mesh(arena, pitch, (crease + far) / 2.0 + Vector3(0, 0.05, 0), Kit.ground("dirt", 3.0, Color(1.0, 0.92, 0.78)), Vector3(0, line, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var out: Vector3 = (crease - far).normalized()
	var side := Vector3(-out.z, 0, out.x)
	for base in [crease + out * 1.3, far - out * 1.0]:
		for k in [-1, 0, 1]:
			Kit.cyl(arena, 0.03, 0.03, 0.75, base + side * k * 0.13 + Vector3(0, 0.38, 0), Kit.mat(Color(0.9, 0.8, 0.55)))
	_actor = Human.new()
	_actor.shirt = Color(0.85, 0.2, 0.15)
	_actor.position = far
	_actor.rotation.y = line + PI
	arena.add_child(_actor)
	for f in [[15.0, 15.0], [15.0, -15.0], [32.0, 19.0], [32.0, -19.0]]:
		var h := Human.new()
		h.shirt = Color(0.85, 0.2, 0.15)
		h.position = arena.field(f[0] + 9.0, f[1])
		h.rotation.y = atan2(h.position.x - crease.x, h.position.z - crease.z)
		arena.add_child(h)
	_bat = Node3D.new()
	Kit.box(_bat, Vector3(0.12, 0.6, 0.05), Vector3(0, -0.62, 0), Kit.mat(Color(0.85, 0.68, 0.42)))
	Kit.cyl(_bat, 0.02, 0.02, 0.3, Vector3(0, -0.2, 0), Kit.mat(Color(0.1, 0.1, 0.1)))
	_bat.position = Vector3(0.28, 1.05, -0.32)
	player.body.add_child(_bat)
	_ball = Node3D.new()
	Kit.ball(_ball, 0.11, Vector3.ZERO, Kit.mat(Color(0.8, 0.05, 0.05), 0.4, 0.0, 0.35))
	arena.add_child(_ball)
	goal = 14 + int(info.hard * 14.0)
	_phase = 0
	_clock = -5.0
	_target = far


## Phases: 0 waiting, 1 ball in the air towards the batsman, 2 after the shot.
func _run_cricket(delta: float) -> void:
	_clock += delta
	_swing = move_toward(_swing, 0.0, delta * 3.0)
	_bat.rotation = Vector3(-0.2 + sin(_swing * PI) * 1.9, 0, sin(_swing * PI) * 0.8)
	player.body.rotation.y = lerp_angle(player.body.rotation.y, main.rig.yaw, 0.2)
	var crease: Vector3 = arena.field(46.0)
	var far: Vector3 = arena.field(27.0)
	_task = "Run %d / %d    Ball %d / 12    Wicket %d / 3" % [score, goal, _shots, _wickets]
	var pressed := Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump")
	var from := far + Vector3(0, 2.1, 0)
	var to: Vector3 = crease + (far - crease).normalized() * 0.7 + Vector3(0, 0.75, 0)
	match _phase:
		0:
			_ball.position = from
			_actor.arms[1].rotation.x = clampf((_clock + 0.6) * 5.0, 0.0, 3.0)
			if _clock >= 0.0:
				_phase = 1
				_clock = 0.0
				_shots += 1
				_ball_time = lerpf(1.25, 0.9, info.hard) * [1.0, 1.15, 0.9, 1.05, 0.95][_shots * 7 % 5]
				_sound("throw")
		1:
			var t := _clock / _ball_time
			_actor.arms[1].rotation.x = maxf(0.0, 3.0 - _clock * 9.0)
			# Bounces once, two thirds of the way down the pitch.
			_ball.position = from.lerp(to, t)
			_ball.position.y = lerpf(2.1, 0.1, t / 0.65) if t < 0.65 else 0.1 + sin((t - 0.65) / 0.35 * PI / 2) * 0.65
			if pressed and _swing <= 0.0:
				_swing = 1.0
				var error := absf(_clock - _ball_time)
				var ease_by := lerpf(1.15, 0.85, info.hard)
				var runs := 0
				for step in [[0.07, 6], [0.13, 4], [0.19, 2], [0.26, 1]]:
					if error < step[0] * ease_by:
						runs = step[1]
						break
				if runs > 0:
					_after_ball(runs)
			elif _clock > _ball_time + 0.28:
				_wickets += 1
				_after_ball(0)
		2:
			if _hit_dir != Vector3.ZERO:
				_ball.position += _hit_dir * delta
				_hit_dir.y -= 9.0 * delta
				if _ball.position.y < 0.1:
					_ball.position.y = 0.1
					_hit_dir = Vector3(_hit_dir.x * 0.9, absf(_hit_dir.y) * 0.4, _hit_dir.z * 0.9)
			if _clock > 0.0:
				if score >= goal:
					_end(true, 3 if _shots <= 7 else (2 if _shots <= 10 else 1))
				elif _shots >= 12 or _wickets >= 3:
					_end(false)
				else:
					_phase = 0
					_clock = -1.0


func _after_ball(runs: int) -> void:
	_phase = 2
	_clock = -1.7
	score += runs
	var ahead: Vector3 = (arena.field(27.0) - arena.field(46.0)).normalized()
	_hit_dir = Vector3.ZERO
	if runs > 0:
		_sound("bat")
		var power: float = {6: 27.0, 4: 22.0, 2: 13.0, 1: 8.0}[runs]
		_hit_dir = ahead.rotated(Vector3.UP, sin(_shots * 2.3) * 0.8) * power + Vector3(0, power * (0.55 if runs == 6 else 0.16), 0)
	if runs == 6:
		Game.bump("sixes")
		Game.say("छक्का! कमाल कर दिया!\n(SIX!)", 1.5, "lv_six")
	elif runs == 0:
		_sound("pot")
		Game.say("आउट हो गए!\n(Out!)", 1.5, "lv_out")
	else:
		Game.say("%d RUN" % runs, 1.4)


# --- Pot shooting ------------------------------------------------------------------

func _setup_target() -> void:
	_stand(arena.field(48.0), Vector3.ZERO)
	player.set_physics_process(false)
	player.body.animate(0.0, true, 0.016)
	main.rig.first_person = true
	main.rig.pitch = 0.0
	goal = 8 + int(info.hard * 5.0)
	_shots = goal + 7 - int(info.hard * 3.0)
	var clay := Kit.mat(Color(0.68, 0.3, 0.14), 0.7)
	var pole := Kit.mat(Color(0.4, 0.27, 0.15))
	for k in goal:
		var stand := Node3D.new()
		var row := k % 3
		stand.position = arena.field(35.0 - row * 5.0, (k - (goal - 1) / 2.0) * 2.3)
		stand.set_meta("home", stand.position)
		stand.set_meta("move", 0.0 if k % 3 != 1 or info.hard < 0.1 else lerpf(0.8, 2.0, info.hard))
		arena.add_child(stand)
		var high := 1.3 + (k * 5 % 4) * 0.55
		stand.set_meta("high", high)
		Kit.cyl(stand, 0.05, 0.06, high - 0.25, Vector3(0, (high - 0.25) / 2, 0), pole)
		var pot := Kit.tower(stand, [[-0.28, 0.12, 0.12, 0, 1], [-0.1, 0.3, 0.3, 0, 1], [0.08, 0.3, 0.3, 0, 1], [0.2, 0.14, 0.14, 0, 1], [0.28, 0.2, 0.2, 0, 1]], clay, Vector3(0, high, 0))
		pot.name = "Pot"
		_things.append(stand)
	time_left = goal * lerpf(5.0, 4.0, info.hard) + 10.0


func pot_at(stand: Node3D) -> Vector3:
	return stand.global_position + Vector3(0, stand.get_meta("high"), 0)


func _run_target(delta: float) -> void:
	_clock += delta
	_swing -= delta
	var out: Vector3 = arena.field(1.0)
	for s in _things:
		s.position = s.get_meta("home") + Vector3(-out.z, 0, out.x) * sin(_clock * 1.3) * s.get_meta("move")
	_task = "Matki %d / %d    Patthar %d" % [score, goal, _shots]
	var cam: Camera3D = main.rig.camera
	var from := cam.global_position
	var aim := -cam.global_basis.z
	# A little help with aiming, mostly for thumbs on a phone.
	var best: Node3D = null
	var best_angle := 0.05 if DisplayServer.is_touchscreen_available() else 0.035
	for s in _things:
		var angle := aim.angle_to(pot_at(s) - from)
		if angle < best_angle:
			best_angle = angle
			best = s
	if not _things.is_empty():
		_target = _things[0].position
	if _swing <= 0.0 and _shots > 0 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump")):
		_swing = 0.45
		_shots -= 1
		_sound("throw")
		var stone := Kit.ball(arena, 0.09, from + aim * 0.6 - ORIGIN + Vector3(0, -0.15, 0), Kit.mat(Color(0.35, 0.33, 0.3)))
		var end := (pot_at(best) if best else from + aim * 40.0) - ORIGIN
		var fly := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		fly.tween_property(stone, "position", end, 0.22 if best else 0.5)
		fly.tween_callback(stone.queue_free)
		if best:
			_things.erase(best)
			fly.tween_callback(_break_pot.bind(best))
	if score == goal:
		_end(true)
	elif _shots == 0 and _swing <= 0.0 and score < goal:
		_end(false)


func _break_pot(stand: Node3D) -> void:
	if not active or not is_instance_valid(stand):
		return
	score += 1
	Game.bump("pots")
	_sound("pot")
	stand.get_node("Pot").queue_free()
	for k in 6:
		var bit := Kit.box(stand, Vector3(0.12, 0.1, 0.04), Vector3(0, stand.get_meta("high"), 0), Kit.mat(Color(0.68, 0.3, 0.14), 0.7))
		var a := k * TAU / 6
		var drop := create_tween().set_parallel()
		drop.tween_property(bit, "position", Vector3(cos(a) * 0.9, 0.05, sin(a) * 0.9), 0.45).set_ease(Tween.EASE_IN)
		drop.tween_property(bit, "rotation", Vector3(a * 3, a, 5), 0.45)


# --- Quiz -----------------------------------------------------------------------------

func _setup_quiz() -> void:
	goal = 5
	var tint := [Color(0.2, 0.5, 1.0, 0.45), Color(0.2, 0.9, 0.4, 0.45), Color(1.0, 0.5, 0.15, 0.45)]
	for k in 3:
		var pad := Node3D.new()
		pad.position = arena.field(29.0, (k - 1) * 8.0)
		arena.add_child(pad)
		Kit.cyl(pad, 2.4, 2.4, 0.14, Vector3(0, 0.12, 0), Kit.mat(tint[k], 1.0, 0.0, 0.6)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var words := Kit.text(pad, "", Vector3(0, 3.0, 0), 72, Color.WHITE, 0.0, true)
		words.name = "Words"
		_things.append(pad)
	_ask_next()


func _ask_next() -> void:
	var offset: int = {"siwan": 0, "nalanda": 5, "bhojpur": 10}[info.id]
	_ask = Districts.QUIZ[offset + _phase]
	_options.assign([_ask[1], _ask[2], _ask[3]])
	_options.shuffle()
	for k in 3:
		_things[k].get_node("Words").text = _options[k]
	_stand(arena.field(40.0), Vector3.ZERO)
	_hold = 0.0
	_clock = 0.0


func _run_quiz(delta: float) -> void:
	_clock += delta
	_target = _things[1].position
	var left := 18.0 - _clock
	if _clock >= 100.0:  # showing the answer
		if _clock > 102.4:
			if _phase == 5:
				_end(score >= 3, clampi(score - 2, 1, 3))
			else:
				_ask_next()
		return
	_task = "Sawal %d / 5:  %s   (%d s)   Sahi: %d" % [_phase + 1, _ask[0], ceili(left), score]
	var on := -1
	for k in 3:
		if player.global_position.distance_to(_things[k].global_position) < 2.4:
			on = k
	_hold = _hold + delta if on >= 0 else 0.0
	if _hold < 0.8 and left > 0.0:
		return
	var right: bool = on >= 0 and _options[on] == _ask[1]
	score += int(right)
	_phase += 1
	_clock = 100.0
	_task = "Sahi jawab: %s    (%d / 5)" % [_ask[1], score]
	_welcome = false
	Game.say(("सही जवाब!\n%s" if right else "गलत जवाब!\n(Right answer: %s)") % _ask[1], 2.2, "lv_right" if right else "lv_wrong")
	_sound("pick" if right else "lose")
