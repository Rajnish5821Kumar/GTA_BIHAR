extends Node3D
## Jointed low-poly person used by the player and NPCs. Faces -Z.

const Kit = preload("res://scripts/kit.gd")

var shirt := Color(0.9, 0.9, 0.85)
var trousers := Color(0.25, 0.27, 0.35)
var skin := Color(0.55, 0.36, 0.24)
var arms: Array[Node3D] = []
var legs: Array[Node3D] = []
var _phase := 0.0


func _ready() -> void:
	Kit.box(self, Vector3(0.46, 0.75, 0.26), Vector3(0, 1.15, 0), Kit.mat(shirt))
	Kit.cyl(self, 0.07, 0.08, 0.12, Vector3(0, 1.56, 0), Kit.mat(skin))
	Kit.ball(self, 0.15, Vector3(0, 1.73, 0), Kit.mat(skin))
	Kit.ball(self, 0.155, Vector3(0, 1.77, 0.025), Kit.mat(Color(0.08, 0.07, 0.07)))
	Kit.box(self, Vector3(0.48, 0.1, 0.28), Vector3(0, 0.8, 0), Kit.mat(shirt.darkened(0.15)))
	# Gamcha (scarf).
	Kit.box(self, Vector3(0.13, 0.7, 0.3), Vector3(-0.15, 1.2, 0), Kit.mat(Color(0.8, 0.2, 0.15)))
	for side in [-1, 1]:
		var arm := _joint(Vector3(side * 0.3, 1.48, 0))
		Kit.box(arm, Vector3(0.13, 0.35, 0.14), Vector3(0, -0.17, 0), Kit.mat(shirt))
		Kit.box(arm, Vector3(0.1, 0.32, 0.1), Vector3(0, -0.5, 0), Kit.mat(skin))
		arms.append(arm)
		var leg := _joint(Vector3(side * 0.12, 0.8, 0))
		Kit.box(leg, Vector3(0.18, 0.72, 0.2), Vector3(0, -0.36, 0), Kit.mat(trousers))
		Kit.box(leg, Vector3(0.16, 0.08, 0.3), Vector3(0, -0.76, -0.05), Kit.mat(Color(0.25, 0.15, 0.1)))
		legs.append(leg)


func _joint(pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	return n


func animate(speed: float, on_floor: bool, delta: float) -> void:
	_phase += delta * (2.0 + speed * 1.7)
	var swing := clampf(speed / 6.0, 0.0, 1.0) * 0.8
	var target := sin(_phase) * swing
	if not on_floor:
		target = 0.6
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		legs[i].rotation = Vector3(lerpf(legs[i].rotation.x, target * s, 0.4), 0, 0)
		arms[i].rotation = Vector3(lerpf(arms[i].rotation.x, -target * s, 0.4), 0, 0)


func sit() -> void:
	for i in 2:
		legs[i].rotation = Vector3(1.0, 0, (0.3 if i == 1 else -0.3))
		arms[i].rotation = Vector3(1.1, 0, 0)
