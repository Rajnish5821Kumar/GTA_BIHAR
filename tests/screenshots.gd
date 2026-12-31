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
	get_tree().quit()


func place(v: CharacterBody3D, pos: Vector3, yaw: float, look: float) -> void:
	if main.player.vehicle:
		main.player.toggle_vehicle()
	v.global_transform = Transform3D(Basis(Vector3.UP, yaw), pos)
	v.reset_physics_interpolation()
	main.player.global_position = pos + Vector3(0, 0, 1.8)
	main.player.toggle_vehicle()
	main.rig.yaw = look


func shot(title: String) -> void:
	await get_tree().create_timer(0.8).timeout
	var from := Time.get_ticks_usec()
	var count := Engine.get_frames_drawn()
	await get_tree().create_timer(1.5).timeout
	var fps := (Engine.get_frames_drawn() - count) * 1e6 / (Time.get_ticks_usec() - from)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://docs/%s.jpg" % title, 0.85)
	print("%s: %.0f fps, %d draw calls" % [title, fps, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
