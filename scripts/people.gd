extends Node3D
## Villagers and city people who walk between two points and step away from fast vehicles.

const Human = preload("res://scripts/human.gd")
const SHIRTS := [Color(0.9, 0.5, 0.1), Color(0.7, 0.15, 0.3), Color(0.2, 0.45, 0.6), Color(0.9, 0.9, 0.85), Color(0.35, 0.55, 0.3), Color(0.55, 0.35, 0.6)]

var player: CharacterBody3D
var walkers: Array[Dictionary] = []


func _ready() -> void:
	# Village lanes.
	for r in [[Vector2(-140, 5.5), Vector2(-30, 5.5)], [Vector2(-70, -5), Vector2(-10, -5.2)], [Vector2(8, 5.5), Vector2(85, 5.5)],
			[Vector2(-63.5, -80), Vector2(-63.5, -12)], [Vector2(43.5, 12), Vector2(43.5, 85)], [Vector2(36.5, -85), Vector2(36.5, -14)],
			[Vector2(-56.5, 14), Vector2(-56.5, 80)], [Vector2(85, -6), Vector2(38, -6)]]:
		_add(r[0], r[1])
	# Patna pavements beside the main road and side streets.
	for x in [650, 740, 830, 920]:
		_add(Vector2(x, 8.5), Vector2(x + 68, 8.5))
		_add(Vector2(x + 68, -11.8), Vector2(x, -11.8))
		_add(Vector2(x, 83), Vector2(x + 68, 83))


func _add(a: Vector2, b: Vector2) -> void:
	var n := walkers.size()
	var h := Human.new()
	h.shirt = SHIRTS[n % SHIRTS.size()]
	h.trousers = Color(0.9, 0.88, 0.8) if n % 3 == 0 else Color(0.25, 0.27, 0.35)
	var start := a.lerp(b, fposmod(n * 0.37, 1.0))
	h.position = Vector3(start.x, 0, start.y)
	add_child(h)
	walkers.append({"node": h, "a": a, "b": b, "to_b": n % 2 == 0, "pace": 1.1 + fposmod(n * 0.23, 0.6)})


func _physics_process(delta: float) -> void:
	for w in walkers:
		var h: Node3D = w.node
		var at := Vector2(h.position.x, h.position.z)
		var goal: Vector2 = w.b if w.to_b else w.a
		if at.distance_to(goal) < 1.0:
			w.to_b = not w.to_b
			continue
		var move: Vector2 = (goal - at).normalized() * w.pace
		var me := Vector2(player.global_position.x, player.global_position.z)
		var gap := at.distance_to(me)
		if gap > 90.0:
			h.position += Vector3(move.x, 0, move.y) * delta
			continue
		if player.vehicle and player.vehicle.velocity.length() > 4.0 and gap < 8.0:
			move = (at - me).normalized() * 4.5
		elif gap < 1.3:
			move = Vector2.ZERO  # stop and look at the player
			h.rotation.y = lerp_angle(h.rotation.y, atan2(at.x - me.x, at.y - me.y), 0.1)
		h.position += Vector3(move.x, 0, move.y) * delta
		if move.length() > 0.1:
			h.rotation.y = lerp_angle(h.rotation.y, atan2(-move.x, -move.y), 0.15)
		h.animate(move.length() * 1.6, true, delta)
