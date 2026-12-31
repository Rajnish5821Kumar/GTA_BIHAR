extends Node
## Plays version 0.1 through real input actions and checks every milestone feature.
## Run: godot --headless --fixed-fps 60 --path . res://tests/smoke_test.tscn -- [walk|mission|suv|crash]

const World = preload("res://scripts/world.gd")
var main: Node3D
var fails := 0


func _ready() -> void:
	for file in DirAccess.get_files_at("res://scripts"):
		if file.ends_with(".gd") and not (load("res://scripts/" + file) as Script).can_instantiate():
			print("RESULT: cannot load ", file)
			get_tree().quit(1)
			return
	main = load("res://scenes/main.tscn").instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	await frames(5)
	check(get_tree().paused, "menu pauses the game at start")
	check(main.rig.camera.global_position.y > 1.0, "camera is above ground behind the menu")
	main.hud.resume()
	await frames(30)
	var args := OS.get_cmdline_user_args()
	for part in ["walk", "mission", "suv", "crash"]:
		if args.is_empty() or part in args:
			await call("test_" + part)
	print("RESULT: ", "PASS" if fails == 0 else "%d FAILED" % fails)
	get_tree().quit(0 if fails == 0 else 1)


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
	var p: CharacterBody3D = main.player
	var m: Node3D = main.mission
	p.global_position = World.CHACHA + Vector3(1.5, 0.1, 1.5)
	await frames(5)
	await tap("interact")
	check(m.step == m.Step.BIKE, "Chacha gives the job")
	check(Game.voice.playing and Game.voice.stream == Game.VOICES.chacha_job, "Chacha speaks out loud")
	await frames(20)
	check(main.mission.chacha.arms[1].rotation.x > 0.3, "Chacha gestures while talking")
	p.global_position = main.bike.global_position + Vector3(0, 0, 1.5)
	await frames(5)
	await tap("vehicle")
	check(p.vehicle == main.bike and m.step == m.Step.PICKUP, "player gets on the motorcycle")
	check(await drive_to(World.DAIRY, 60), "bike drives to the dairy")
	await frames(10)
	check(m.step == m.Step.DELIVER and main.bike.cargo.visible, "milk is loaded")
	check(Game.voice.stream == Game.VOICES.dairy_loaded, "dairy owner speaks")
	var cash: int = Game.money
	check(await drive_to(World.CHAI_SHOP, 110), "bike drives to Patna in time")
	await frames(10)
	check(m.step == m.Step.DONE, "mission passes")
	check(Game.money == cash + 500, "reward is paid")
	check(Game.voice.stream == Game.VOICES.gupta_thanks, "Gupta Ji speaks")
	print("  time left %.0f s, fuel %.0f%%, damage %.0f%%" % [m.time_left, main.bike.fuel, main.bike.damage])
	await tap("vehicle")
	check(p.vehicle == null and p.body.visible, "player gets off")


func test_suv() -> void:
	print("suv")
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
	await frames(5)
	check(world_lights_on(), "street lights come on at night")


func world_lights_on() -> bool:
	return main.world.night_lights[0].visible
