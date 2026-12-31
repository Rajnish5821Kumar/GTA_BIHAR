extends Node3D
## Villagers and city people who walk between two points and step away from fast vehicles.

const Human = preload("res://scripts/human.gd")
const SHIRTS := [Color(0.9, 0.5, 0.1), Color(0.7, 0.15, 0.3), Color(0.2, 0.45, 0.6), Color(0.9, 0.9, 0.85), Color(0.35, 0.55, 0.3), Color(0.55, 0.35, 0.6)]

var player: CharacterBody3D
var walkers: Array[Dictionary] = []
var _kids: Array[Node3D] = []
var _time := 0.0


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
	_add_kids()


## Three children chasing each other near the temple.
func _add_kids() -> void:
	for k in 3:
		var h := Human.new()
		h.child = true
		h.shirt = [Color(0.8, 0.25, 0.2), Color(0.2, 0.45, 0.7), Color(0.85, 0.7, 0.2)][k]
		h.trousers = Color(0.2, 0.22, 0.32)
		add_child(h)
		_kids.append(h)


func _add(a: Vector2, b: Vector2) -> void:
	var n := walkers.size()
	var h := Human.new()
	h.shirt = SHIRTS[n % SHIRTS.size()]
	h.female = n % 3 == 1
	h.trousers = Color(0.9, 0.88, 0.8) if n % 3 == 0 else Color(0.25, 0.27, 0.35)
	var start := a.lerp(b, fposmod(n * 0.37, 1.0))
	h.position = Vector3(start.x, 0, start.y)
	add_child(h)
	walkers.append({"node": h, "female": h.female, "a": a, "b": b, "to_b": n % 2 == 0, "pace": 1.1 + fposmod(n * 0.23, 0.6)})


func _physics_process(delta: float) -> void:
	_time += delta
	for k in _kids.size():
		var angle := _time * 0.62 + k * 0.9
		var ring := 4.0 + sin(_time * 0.5 + k) * 0.7
		_kids[k].position = Vector3(28 + cos(angle) * ring, 0, 37 + sin(angle) * ring)
		_kids[k].rotation.y = PI - angle
		_kids[k].animate(3.4, true, delta)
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
