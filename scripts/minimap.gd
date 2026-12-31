extends Control
## Round minimap, drawn from the road list and rotated with the camera.

const SCALE := 0.85
const RADIUS := 82.0

var world: Node3D
var player: CharacterBody3D
var rig: Node3D
var mission: Node3D
var business: Node3D
var levels: Node3D


func _process(_delta: float) -> void:
	queue_redraw()


func _to_map(p: Vector2) -> Vector2:
	var here := Vector2(player.global_position.x, player.global_position.z)
	return (p - here).rotated(rig.yaw) * SCALE


func _draw() -> void:
	draw_set_transform(Vector2(RADIUS, RADIUS))
	draw_circle(Vector2.ZERO, RADIUS, Color(0.2, 0.3, 0.17, 0.9))
	var map: Node3D = levels.arena if levels.active else world
	var shift := Vector2(map.position.x, map.position.z)
	for r in map.roads:
		var a := _to_map(r[0] + shift)
		var b := _to_map(r[1] + shift)
		var hit := Geometry2D.segment_intersects_circle(a, b, Vector2.ZERO, RADIUS)
		var back := Geometry2D.segment_intersects_circle(b, a, Vector2.ZERO, RADIUS)
		var inside := a.length() < RADIUS
		if hit < 0.0 and back < 0.0 and not inside:
			continue
		var start := a if inside else a.lerp(b, hit)
		var end := b if b.length() < RADIUS else b.lerp(a, back)
		draw_line(start, end, Color(0.75, 0.75, 0.72), maxf(3.0, r[2] * SCALE * 0.7))
	for v in get_tree().get_nodes_in_group("vehicles"):
		var p := _to_map(Vector2(v.global_position.x, v.global_position.z))
		if p.length() < RADIUS - 4 and v != player.vehicle:
			draw_circle(p, 4.0, Color(0.35, 0.7, 1.0))
	for id in business.LIST:
		var at: Vector3 = business.LIST[id].at
		var b := _to_map(Vector2(at.x, at.z))
		if b.length() < RADIUS - 5:
			draw_rect(Rect2(b - Vector2(4, 4), Vector2(8, 8)), Color(1, 0.55, 0.2) if business.level(id) else Color(0.3, 0.95, 0.45))
	var t: Vector3 = levels.target() if levels.active else mission.target()
	var goal := _to_map(Vector2(t.x, t.z)).limit_length(RADIUS - 7)
	draw_circle(goal, 6.0, Color(1, 0.8, 0.1))
	if Game.waypoint != Vector3.INF and not levels.active:
		var flag := _to_map(Vector2(Game.waypoint.x, Game.waypoint.z)).limit_length(RADIUS - 7)
		draw_circle(flag, 7.0, Color.WHITE)
		draw_circle(flag, 5.0, Color("c93a2b"))
	var facing: float = player.vehicle.rotation.y if player.vehicle else player.body.rotation.y
	var turn: float = rig.yaw - facing
	var arrow := PackedVector2Array()
	for q in [Vector2(0, -9), Vector2(6, 7), Vector2(0, 3), Vector2(-6, 7)]:
		arrow.append(q.rotated(turn))
	draw_colored_polygon(arrow, Color.WHITE)
	draw_arc(Vector2.ZERO, RADIUS, 0, TAU, 64, Color("1b1220"), 8.0, true)
	draw_arc(Vector2.ZERO, RADIUS, 0, TAU, 64, Color("f7a823"), 3.0, true)
	var north := Vector2(0, -RADIUS).rotated(rig.yaw)
	draw_circle(north, 10.0, Color("1b1220"))
	draw_string(ThemeDB.fallback_font, north + Vector2(-10, 5), "N", HORIZONTAL_ALIGNMENT_CENTER, 20, 14, Color("f7a823"))
