extends Node
## Renders the README pictures into docs/ and prints the frame rate at each spot.
## Run: godot --path . --disable-vsync res://tests/screenshots.tscn

var main: Node3D


func _ready() -> void:
	Game.save_path = "user://screenshot_save.json"
	main = load("res://scenes/main.tscn").instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	await shot("menu")
	main.hud.resume()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	main.player.body.rotation.y = -PI / 2
	await shot("village")
	main.player.global_position = Vector3(28, 0.1, -4)
	await shot("business")
	place(main.bike, Vector3(250, 0.1, 3), -PI / 2, -PI / 2 + 0.5)
	await shot("highway")
	place(main.suv, Vector3(745, 0.1, 3), -PI / 2, -PI / 2 + 0.4)
	await shot("patna")
	main.hour = 20.0
	main.suv.toggle_lights()
	await shot("night")
	main.hour = 17.3
	place(main.suv, Vector3(820, 0.1, 205), PI, PI + 0.4)
	main.hud._touch.visible = true
	await shot("ghat")
	main.hud._touch.visible = false
	main.hour = 9.0
	main.hud._play.visible = false
	place(main.bike, Vector3(300, 0.1, 5), -PI / 2, 0.0)
	await close("near_bike", Vector3(302.5, 1.6, 2.6), Vector3(300, 0.8, 5))
	place(main.suv, Vector3(300, 0.1, -3), -PI / 2, 0.0)
	await close("near_suv", Vector3(304.5, 1.9, 1.0), Vector3(300, 0.8, -3))
	await close("near_suv_back", Vector3(295.5, 1.9, 0.5), Vector3(300, 0.8, -3))
	main.player.toggle_vehicle()
	main.player.global_position = Vector3(-14, 0.1, -9)
	main.player.body.rotation.y = 0.4
	await close("near_player", Vector3(-15, 1.5, -11.2), Vector3(-14, 1.05, -9))
	await close("near_chacha", Vector3(3.4, 1.6, -6.6), Vector3(2, 1.2, -8.5))
	await close("near_house", Vector3(-28, 2.2, 2), Vector3(-20, 1.6, -15))
	get_tree().quit()


func close(title: String, from: Vector3, at: Vector3) -> void:
	var cam := Camera3D.new()
	cam.fov = 50
	add_child(cam)
	cam.look_at_from_position(from, at)
	cam.make_current()
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("user://%s.jpg" % title, 0.9)
	print("saved ", ProjectSettings.globalize_path("user://%s.jpg" % title))
	cam.free()


func place(v: CharacterBody3D, pos: Vector3, yaw: float, look: float) -> void:
	if main.player.vehicle:
		main.player.toggle_vehicle()
	v.global_transform = Transform3D(Basis(Vector3.UP, yaw), pos)
	v.reset_physics_interpolation()
	main.player.global_position = pos + Vector3(0, 0, 1.8)
	main.player.toggle_vehicle()
	main.rig.yaw = look


func shot(title: String) -> void:
	await get_tree().create_timer(1.6 if title == "night" else 0.8).timeout
	var from := Time.get_ticks_usec()
	var count := Engine.get_frames_drawn()
	await get_tree().create_timer(1.5).timeout
	var fps := (Engine.get_frames_drawn() - count) * 1e6 / (Time.get_ticks_usec() - from)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://docs/%s.jpg" % title, 0.85)
	print("%s: %.0f fps, %d draw calls" % [title, fps, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
