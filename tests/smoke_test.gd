extends Node
## Plays version 0.1 through real input actions and checks every milestone feature.
## Run: godot --headless --fixed-fps 60 --path . res://tests/smoke_test.tscn -- [walk|mission|suv|crash|business|traffic|audio]

const World = preload("res://scripts/world.gd")
var main: Node3D
var fails := 0


func _ready() -> void:
	for file in DirAccess.get_files_at("res://scripts"):
		if file.ends_with(".gd") and not (load("res://scripts/" + file) as Script).can_instantiate():
			print("RESULT: cannot load ", file)
			get_tree().quit(1)
			return
	# Never touch the player's real save file.
	Game.save_path = "user://test_%s.json" % "_".join(OS.get_cmdline_user_args())
	DirAccess.remove_absolute(Game.save_path)
	await start_game()
	var args := OS.get_cmdline_user_args()
	for part in ["walk", "mission", "suv", "crash", "business", "traffic", "audio"]:
		if args.is_empty() or part in args:
			await call("test_" + part)
	DirAccess.remove_absolute(Game.save_path)
	print("RESULT: ", "PASS" if fails == 0 else "%d FAILED" % fails)
	get_tree().quit(0 if fails == 0 else 1)


func start_game() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	await frames(5)
	check(get_tree().paused, "menu pauses the game at start")
	check(main.rig.camera.global_position.y > 1.0, "camera is above ground behind the menu")
	main.hud.resume()
	await frames(30)


func check(ok: bool, what: String) -> void:
	print("  ok   " if ok else "  FAIL ", what)
	if not ok:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func press(action: String, down := true) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = down
	Input.parse_input_event(e)


func tap(action: String) -> void:
	press(action)
	await frames(2)
	press(action, false)
	await frames(2)


func release_all() -> void:
	for a in ["forward", "back", "left", "right", "jump", "sprint"]:
		Input.action_release(a)


## Drives with throttle, brake and steering only, like a player would.
func drive_to(goal: Vector3, seconds: float) -> bool:
	var v: CharacterBody3D = main.player.vehicle
	for i in int(seconds * 60):
		var to := goal - v.global_position
		to.y = 0
		var dist := to.length()
		var s: float = v.speed()
		if dist < 3.5 and absf(s) < 1.0:
			release_all()
			return true
		var angle: float = (-v.global_basis.z).signed_angle_to(to, Vector3.UP)
		release_all()
		if absf(angle) > 0.03:
			Input.action_press("left" if angle > 0 else "right", clampf(absf(angle) * 2.0, 0.25, 1.0))
		var want := minf(sqrt(maxf(0.0, dist - 2.0) * 14.0), 5.0 if absf(angle) > 0.5 else 99.0)
		if s < want:
			Input.action_press("forward", 1.0)
		elif s > want + 1.0:
			Input.action_press("back", 1.0)
		await frames(1)
	release_all()
	print("  stuck at ", v.global_position, " heading for ", goal)
	return false


func test_walk() -> void:
	print("walk")
	var p: CharacterBody3D = main.player
	check(p.is_on_floor(), "player stands on the ground")
	var from := p.global_position
	Input.action_press("forward")
	await frames(60)
	var walked := p.global_position.distance_to(from)
	Input.action_press("sprint")
	from = p.global_position
	await frames(60)
	var ran := p.global_position.distance_to(from)
	release_all()
	check(walked > 2.0, "walks (%.1f m in 1 s)" % walked)
	check(ran > walked * 1.5, "runs faster (%.1f m in 1 s)" % ran)
	check(Game.stamina < 100.0, "running uses stamina")
	await frames(30)
	Input.action_press("jump")
	await frames(10)
	check(p.global_position.y > 0.4, "jumps")
	release_all()
	await frames(60)
	check(p.is_on_floor(), "lands again")
	var fp: bool = main.rig.first_person
	await tap("camera")
	check(main.rig.first_person != fp, "camera view switches")
	await tap("camera")
	for level in [0, 1, 2]:
		Game.set_quality(level, false)
		check(main._sun.shadow_enabled == (level > 0) and get_tree().get_nodes_in_group("grass")[0].visible == (level > 0), "graphics level %d applies" % level)
	var touch: Control = main.hud._touch
	var screen := touch.get_viewport_rect()
	var on_screen := touch.size.x > 600.0
	for b in touch._buttons:
		on_screen = on_screen and screen.encloses(Rect2(b.global_position, Vector2(92, 92)))
	check(on_screen, "touch buttons are all on screen")
	touch.visible = true
	var finger := InputEventScreenTouch.new()
	finger.position = touch._center + Vector2(0, -80)
	finger.pressed = true
	touch._input(finger)
	check(Input.get_action_strength("forward") > 0.5, "touch stick moves the player")
	finger.pressed = false
	touch._input(finger)
	check(Input.get_action_strength("forward") == 0.0, "touch stick releases")
	touch.visible = false
	main.hud.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	check(get_tree().paused and main.hud._menu.visible, "Android Back button opens the pause menu")
	main.hud.resume()


func test_mission() -> void:
	print("mission")
	clear_roads()
	var p: CharacterBody3D = main.player
	var m: Node3D = main.mission
	p.global_position = World.CHACHA + Vector3(1.5, 0.1, 1.5)
	await frames(5)
	await tap("interact")
	check(m.step == m.Step.BIKE, "Chacha gives the job")
	check(Audio.line == "chacha_yes" and Audio.speaker == main.mission.chacha, "Chacha answers out loud")
	await frames(20)
	check(main.mission.chacha.arms[1].rotation.x > 0.3, "Chacha gestures while talking")
	p.global_position = main.bike.global_position + Vector3(0, 0, 1.5)
	await frames(5)
	await tap("vehicle")
	check(p.vehicle == main.bike and m.step == m.Step.PICKUP, "player gets on the motorcycle")
	check(await drive_to(World.DAIRY, 60), "bike drives to the dairy")
	await frames(10)
	check(m.step == m.Step.DELIVER and main.bike.cargo.visible, "milk is loaded")
	check(Audio.line == "dairy_loaded", "dairy owner speaks")
	var cash: int = Game.money
	check(await drive_to(World.CHAI_SHOP, 110), "bike drives to Patna in time")
	await frames(10)
	check(m.step == m.Step.DONE, "mission passes")
	check(Game.money == cash + 500, "reward is paid")
	check(Audio.line == "gupta_thanks", "Gupta Ji speaks")
	print("  time left %.0f s, fuel %.0f%%, damage %.0f%%" % [m.time_left, main.bike.fuel, main.bike.damage])
	await tap("vehicle")
	check(p.vehicle == null and p.body.visible, "player gets off")


func test_suv() -> void:
	print("suv")
	clear_roads()
	var p: CharacterBody3D = main.player
	p.global_position = main.suv.global_position + Vector3(0, 0, 2.2)
	await frames(5)
	await tap("vehicle")
	check(p.vehicle == main.suv, "player enters the SUV")
	Input.action_press("forward")
	await frames(240)
	var top: float = main.suv.speed()
	check(top > 15.0, "SUV accelerates (%.0f km/h in 4 s)" % (top * 3.6))
	await tap("vehicle")
	check(p.vehicle == main.suv, "cannot jump out at speed")
	release_all()
	Input.action_press("jump")
	await frames(180)
	release_all()
	check(absf(main.suv.speed()) < 0.5, "handbrake stops it")
	var yaw: float = main.suv.rotation.y
	Input.action_press("forward")
	Input.action_press("left")
	await frames(60)
	release_all()
	check(wrapf(main.suv.rotation.y - yaw, -PI, PI) > 0.2, "steers left")
	Input.action_press("jump")
	await frames(120)
	release_all()
	await tap("lights")
	check(main.suv._lamps[0].visible, "headlights switch on")
	main.suv.global_position = World.PUMP + Vector3(0, 0.1, -4)
	main.suv.fuel = 50.0
	Game.add_money(100)
	var cash: int = Game.money
	await frames(180)
	check(main.suv.fuel > 98.0 and Game.money < cash, "petrol pump refuels for money")
	await tap("vehicle")
	check(p.vehicle == null, "player leaves the SUV")


func test_crash() -> void:
	print("crash")
	clear_roads()
	var p: CharacterBody3D = main.player
	var b: CharacterBody3D = main.bike
	p.global_position = b.global_position + Vector3(0, 0, 1.5)
	await frames(5)
	await tap("vehicle")
	# Straight at a Patna building.
	b.global_transform = Transform3D(Basis(), Vector3(703, 0.1, 0))
	b.velocity = Vector3(0, 0, -24)
	await frames(90)
	check(b.damage > 5.0, "crash damages the bike (%.0f%%)" % b.damage)
	check(Game.health < 100.0, "crash hurts the rider (%.0f health)" % Game.health)
	Game.hurt(200.0)
	await frames(5)
	check(Game.health > 99.0 and p.vehicle == null, "player recovers after being knocked out")
	check(p.global_position.distance_to(World.HOME) < 1.0, "player wakes up at home")
	main.hour = 22.0
	await frames(70)  # the sky refreshes once a second
	check(world_lights_on(), "street lights come on at night")


func world_lights_on() -> bool:
	return main.world.night_lights[0].visible


## The simple test driver cannot overtake, so its routes are kept empty.
func clear_roads() -> void:
	main.traffic.active = false
	for car in main.traffic.cars:
		car.body.position.y = -50.0


func test_business() -> void:
	print("business and saving")
	var p: CharacterBody3D = main.player
	var shop: Node3D = main.business
	p.global_position = shop.LIST.chai.at + Vector3(0, 0.1, 1)
	await frames(5)
	check(shop.prompt().contains("500"), "shop shows its price")
	await tap("interact")
	check(shop.level("chai") == 0 and Audio.line == "no_money", "cannot buy without money")
	Game.add_money(3000)
	var cash: int = Game.money
	await tap("interact")
	check(shop.level("chai") == 0 and Game.money == cash, "first press only asks")
	await tap("interact")
	check(shop.level("chai") == 1 and Game.money == cash - 500, "second press buys the shop")
	await tap("interact")
	await tap("interact")
	check(shop.level("chai") == 2 and shop.hourly_income() == 60, "upgrade doubles the income")
	cash = Game.money
	main.hour = 9.999
	await frames(10)
	check(Game.money == cash + 60, "income arrives each game hour")
	main.bike.park_at(Vector3(60, 0.1, 4), 1.0)
	main.bike.fuel = 42.0
	main.mission.completed = 2
	await frames(5)
	cash = Game.money
	main.save_game()
	check(FileAccess.file_exists(Game.save_path), "game saves")
	remove_child(main)
	main.queue_free()
	Game.money = 0
	Game.owned = {}
	main = load("res://scenes/main.tscn").instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	await frames(5)
	check(main.hud._start_button.text == "Continue", "menu offers Continue")
	main.hud._start()
	await frames(10)
	check(Game.money == cash and main.business.level("chai") == 2, "money and shop are restored")
	check(main.mission.completed == 2, "mission progress is restored")
	check(main.player.global_position.distance_to(shop_spot()) < 2.0, "player position is restored")
	check(absf(main.bike.fuel - 42.0) < 0.5 and main.bike.global_position.distance_to(Vector3(60, 0, 4)) < 1.0, "bike is restored")
	var f := FileAccess.open(Game.save_path, FileAccess.WRITE)
	f.store_string("{broken")
	f.close()
	check(Game.read_save().is_empty(), "a damaged save is ignored safely")


func shop_spot() -> Vector3:
	return main.business.LIST.chai.at + Vector3(0, 0, 1)


func test_traffic() -> void:
	print("traffic and people")
	var cars: Array = main.traffic.cars
	var travelled: Array[float] = []
	var last: Array[Vector3] = []
	for c in cars:
		travelled.append(0.0)
		last.append(c.body.global_position)
	var walker: Node3D = main.people.walkers[0].node
	var from := walker.global_position
	var closest := 99.0
	for i in 60 * 60:
		await frames(1)
		if i % 10 == 0:
			for n in cars.size():
				var at: Vector3 = cars[n].body.global_position
				travelled[n] += at.distance_to(last[n])
				last[n] = at
			for a in 10:  # highway vehicles must never drive into each other
				for b in range(a + 1, 10):
					var gap: float = last[a].distance_to(last[b]) - (cars[a].spec.length + cars[b].spec.length) / 2.0
					if absf(last[a].z - last[b].z) < 1.0:
						closest = minf(closest, gap)
	check(travelled.min() > 200.0, "every vehicle keeps moving (least %.0f m in 60 s)" % travelled.min())
	check(closest > 0.5, "highway vehicles keep apart (closest %.1f m)" % closest)
	check(walker.global_position.distance_to(from) > 5.0 or main.people.walkers[0].to_b == false, "villagers walk around")
	# Park the SUV in front of a highway vehicle.
	var car: Dictionary = cars[1]
	for c in cars:
		if absf(c.body.global_position.z + 3.0) < 0.2 and c.body.global_position.x < 900.0:
			car = c
	var ahead: Vector3 = car.body.global_position + Vector3(40, 0.1, 0)
	main.suv.park_at(ahead, -PI / 2)
	await frames(600)
	var space: float = main.suv.global_position.x - car.body.global_position.x - (car.spec.length + main.suv.spec.length) / 2.0
	check(car.speed < 0.1 and space > 0.5, "traffic stops behind a parked vehicle (%.1f m gap)" % space)
	check(main.suv.global_position.distance_to(ahead) < 1.0, "the parked vehicle is not pushed")


## The seven sound scenarios: approach, talk, engine, road comments, market, pause, restart.
func test_audio() -> void:
	print("audio")
	clear_roads()
	var p: CharacterBody3D = main.player
	var b: CharacterBody3D = main.bike
	for file in DirAccess.get_files_at("res://audio/voice"):
		if file.ends_with(".wav"):
			var title := file.trim_suffix(".wav")
			if not Audio.VoiceData.MOUTH.has(title) or Audio.voice(title).get_length() < 0.8:
				check(false, "voice line is complete: " + title)
	check(main.chatter.TEXT.size() == main.chatter.RIDE.size() + main.chatter.CLOSE.size() + main.chatter.GREET.size(), "every comment has subtitles")
	p.global_position = World.CHACHA + Vector3(4, 0.1, 2)
	await frames(8)
	check(Audio.line == "chacha_job" and Audio._near.playing, "1. Chacha speaks when approached")
	check(main.hud._speech.visible and main.hud._speech.text.contains("का हो बबुआ"), "1. his subtitle appears with the voice")
	var widest := 0.0
	for i in 60:
		await frames(1)
		widest = maxf(widest, main.mission.chacha.mouth.scale.y)
	check(widest > 2.0, "1. his lips move")
	p.global_position = World.CHACHA + Vector3(1.5, 0.1, 1.5)
	await frames(5)
	await tap("interact")
	check(Audio.line == "chacha_yes" and not Audio._flat.playing, "2. TALK gets a spoken answer, with no overlap")
	Audio.hush()
	p.global_position = b.global_position + Vector3(0, 0, 1.5)
	await frames(5)
	await tap("vehicle")
	check(b._starter.playing and b._idle.playing, "3. engine starts with sound")
	await frames(90)
	var low: float = b._run.pitch_scale
	var spoken: Array[String] = []
	var gears := {}
	b.park_at(Vector3(-140, 0.1, 0), -PI / 2)
	main.chatter._wait = 0.0
	for lap in 2:
		b.park_at(Vector3(-140, 0.1, 0), -PI / 2)
		Input.action_press("forward")
		for i in 520:
			await frames(1)
			gears[b.gear] = true
			if Audio.line != "" and Audio.line not in spoken:
				spoken.append(Audio.line)
			if b.speed() > 12.0:
				Input.action_release("forward")
			elif b.speed() < 10.0:
				Input.action_press("forward")
	check(gears.size() >= 3 and b._run.pitch_scale > low + 0.1, "3. gears change and the engine note rises")
	check(b._surface == "road_dirt", "3. dirt road sound on the village road")
	check("road_1" in spoken and spoken.size() >= 3, "4. people comment as the bike passes: %s" % [spoken])
	Input.action_release("forward")
	Input.action_press("back")
	b.velocity = -b.global_basis.z * 20.0
	await frames(20)
	check(b._squeal.volume_db > -20.0, "3. brakes make a sound")
	release_all()
	b.park_at(Vector3(770, 0.1, 0), -PI / 2)
	Audio.hush()
	main.ambience.played.clear()
	await frames(60 * 45)
	var heard: Dictionary = main.ambience.played
	check(main.ambience.city > 0.99 and main.ambience._beds.city_traffic.volume_db > -6.0, "5. city traffic is heard in Patna")
	var near := 0
	for q in main.ambience._loops:
		near += int(q.playing)
	check(near >= 1 and near < main.ambience._loops.size(), "5. only nearby crowds are playing")
	check(main.ambience._beds.city_traffic.playing and not main.ambience._beds.wind_1.playing, "5. the city sound replaces the wind")
	check(heard.has("vendor_1") and heard.size() >= 4, "5. market and city sounds: %s" % [heard.keys()])
	Audio.speak("station")
	await frames(10)
	var at: float = Audio._started
	main.hud._open_menu()
	await frames(30)
	check(Audio._started == at and not Audio.can_process() and not b.can_process(), "6. pausing stops voices and engine")
	main.hud.resume()
	await frames(10)
	check(Audio._started > at, "6. sound continues after the pause")
	var volume: float = Audio.volumes["Voice"]
	Audio.set_volume("Voice", 0.0, false)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Voice")), "dialogue volume slider works")
	Audio.set_volume("Voice", volume, false)
	remove_child(main)
	main.queue_free()
	await start_game()
	clear_roads()
	main.player.global_position = World.CHACHA + Vector3(4, 0.1, 2)
	await frames(8)
	check(Audio.line == "chacha_job", "7. Chacha speaks again after a restart")
	main.player.global_position = main.bike.global_position + Vector3(0, 0, 1.5)
	await frames(5)
	await tap("vehicle")
	check(main.bike._starter.playing, "7. engine sound works after a restart")
