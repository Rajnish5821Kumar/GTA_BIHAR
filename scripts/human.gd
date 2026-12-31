extends Node3D
## Jointed person used by the player and NPCs. Faces -Z, about 1.75 m tall.

const Kit = preload("res://scripts/kit.gd")
const SKINS := [Color(0.62, 0.42, 0.29), Color(0.68, 0.47, 0.33), Color(0.52, 0.34, 0.23)]

static var _count := 0

var shirt := Color(0.9, 0.9, 0.85)
var trousers := Color(0.25, 0.27, 0.35)
var own_cloth: StandardMaterial3D  # set for the player, whose clothes can change
var face: Node3D
var female := false
var child := false
var mouth: Node3D
var arms: Array[Node3D] = []
var elbows: Array[Node3D] = []
var legs: Array[Node3D] = []
var knees: Array[Node3D] = []
var _phase := 0.0
var _trunk: Node3D


func _ready() -> void:
	var variant := _count
	_count += 1
	var kurta := variant % 3 != 0 and not child  # long Indian shirt
	if child:
		scale = Vector3.ONE * 0.66
	var cloth := Kit.mat(shirt.lerp(Color(0.5, 0.47, 0.43), 0.28).darkened(0.08), 0.95)
	if own_cloth:
		cloth = own_cloth
	var pants := Kit.mat(trousers.darkened(0.22), 0.95)
	var skin := Kit.mat(SKINS[variant % SKINS.size()], 0.6)
	var hair := Kit.mat(Color(0.03, 0.025, 0.022), 0.55)
	_trunk = Node3D.new()
	add_child(_trunk)
	face = _joint(_trunk, Vector3(0, -0.215, 0))
	face.scale = Vector3(1.14, 1.1, 1.08)
	Kit.tower(_trunk, [[0.84, 0.165, 0.115, 0, 0.8], [0.98, 0.155, 0.11, 0, 0.85], [1.12, 0.16, 0.112, 0, 0.85], [1.3, 0.188, 0.12, 0, 0.8],
		[1.38, 0.196, 0.108, 0.005, 0.9], [1.425, 0.17, 0.09, 0.008, 1], [1.455, 0.115, 0.075, 0.01, 1], [1.48, 0.075, 0.065, 0.01, 1]], cloth)
	if female:
		_saree(cloth)
	elif kurta:
		Kit.tower(_trunk, [[0.58, 0.215, 0.155, 0, 0.75], [0.75, 0.195, 0.138, 0, 0.8], [0.95, 0.163, 0.118, 0, 0.85]], cloth)
		for k in 3:
			Kit.ball(_trunk, 0.008, Vector3(0, 1.4 - k * 0.07, -0.117 - k * 0.002), Kit.mat(Color(0.9, 0.88, 0.8)))
	else:
		Kit.tower(_trunk, [[0.86, 0.168, 0.12, 0, 0.8], [0.9, 0.166, 0.119, 0, 0.8]], Kit.mat(Color(0.12, 0.07, 0.04), 0.5))
	_head(face, skin, hair, variant)
	Kit.merge(face)
	if variant % 2 == 0 and not female and not child:  # gamcha around the neck
		var red := Kit.mat(Color(0.5, 0.09, 0.07), 0.95)
		Kit.tower(_trunk, [[1.43, 0.14, 0.11, 0.01, 1], [1.47, 0.115, 0.1, 0.01, 1], [1.5, 0.085, 0.08, 0.01, 1]], red)
		for x in [-0.085, 0.09]:
			Kit.hull(_trunk, [[-0.01, 0.034, -0.34, 0, 0.3], [0.01, 0.034, -0.34, 0, 0.3]], red, Vector3(x, 1.45, -0.122), Vector3(-0.03, 0, 0))
	for side in [-1, 1]:
		var arm := _joint(self, Vector3(side * 0.19, 1.375, 0.005))
		Kit.ball(arm, 0.056, Vector3.ZERO, cloth)
		Kit.tower(arm, [[0.0, 0.058, 0.06, 0, 1], [-0.14, 0.052, 0.055, 0, 1], [-0.28, 0.045, 0.047, 0, 1]], cloth)
		var elbow := _joint(arm, Vector3(0, -0.27, 0))
		Kit.tower(elbow, [[0.02, 0.043, 0.044, 0, 1], [-0.1, 0.042, 0.042, 0, 1], [-0.23, 0.027, 0.03, 0, 1]], cloth if kurta else skin)
		Kit.tower(elbow, [[-0.22, 0.024, 0.03, 0, 1], [-0.28, 0.022, 0.042, -0.004, 0.9], [-0.35, 0.018, 0.036, -0.012, 0.9], [-0.4, 0.012, 0.022, -0.018, 1]], skin)
		arms.append(arm)
		elbows.append(elbow)
		var leg := _joint(self, Vector3(side * 0.088, 0.87, 0))
		Kit.tower(leg, [[0.03, 0.085, 0.1, 0, 0.9], [-0.18, 0.078, 0.088, 0, 1], [-0.42, 0.058, 0.063, 0, 1]], pants)
		var knee := _joint(leg, Vector3(0, -0.41, 0))
		Kit.tower(knee, [[0.02, 0.057, 0.062, 0, 1], [-0.13, 0.056, 0.064, 0.008, 1], [-0.39, 0.045, 0.05, 0, 1]], pants)
		Kit.hull(knee, [[-0.17, 0.028, -0.46, -0.425, 0.8], [-0.12, 0.042, -0.46, -0.405, 0.8], [-0.02, 0.043, -0.46, -0.37, 0.7], [0.06, 0.036, -0.46, -0.38, 0.8]], Kit.mat(Color(0.1, 0.06, 0.04), 0.5))
		legs.append(leg)
		knees.append(knee)
		for part: Node3D in [arm, elbow, leg, knee]:
			Kit.merge(part)
	Kit.merge(_trunk)


func _head(on: Node3D, skin: Material, hair: Material, variant: int) -> void:
	Kit.tower(on, [[1.44, 0.052, 0.055, 0.012, 1], [1.57, 0.047, 0.05, 0.0, 1]], skin)
	Kit.tower(on, [[1.525, 0.028, 0.026, -0.042, 1], [1.545, 0.046, 0.055, -0.026, 0.95], [1.59, 0.062, 0.08, -0.008, 0.95], [1.65, 0.071, 0.09, 0, 1],
		[1.7, 0.072, 0.092, 0.003, 1], [1.745, 0.062, 0.08, 0.006, 1], [1.768, 0.035, 0.05, 0.008, 1]], skin)
	# Hair, set back from the forehead.
	Kit.tower(on, [[1.61, 0.066, 0.055, 0.045, 1], [1.67, 0.077, 0.075, 0.026, 1], [1.72, 0.078, 0.09, 0.012, 1], [1.765, 0.066, 0.083, 0.006, 1], [1.79, 0.035, 0.05, 0.004, 1]], hair)
	Kit.hull(on, [[-0.024, 0.008, -0.014, 0.004, 0.8], [0.02, 0.014, -0.016, 0.03, 0.8]], skin, Vector3(0, 1.633, -0.088))
	mouth = _joint(on, Vector3(0, 1.583, -0.083))
	Kit.box(mouth, Vector3(0.036, 0.007, 0.01), Vector3.ZERO, Kit.mat(Color(0.26, 0.09, 0.08)))
	if female:
		Kit.ball(on, 0.05, Vector3(0, 1.66, 0.105), hair)
		Kit.ball(on, 0.006, Vector3(0, 1.7, -0.091), Kit.mat(Color(0.6, 0.03, 0.03)))  # bindi
	elif variant % 2 == 0 and not child:
		Kit.box(on, Vector3(0.056, 0.013, 0.014), Vector3(0, 1.603, -0.089), hair)
	for x in [-0.029, 0.029]:
		Kit.hull(on, [[-0.004, 0.011, -0.005, 0.005, 1], [0.006, 0.013, -0.006, 0.006, 1]], Kit.mat(Color(0.72, 0.69, 0.65), 0.4), Vector3(x, 1.66, -0.086))
		Kit.ball(on, 0.0055, Vector3(x, 1.6605, -0.0875), Kit.mat(Color(0.05, 0.03, 0.02), 0.2))
		Kit.box(on, Vector3(0.032, 0.007, 0.01), Vector3(x, 1.676, -0.086), hair)
		Kit.hull(on, [[-0.015, 0.008, -0.028, 0.024, 0.8], [0.014, 0.007, -0.02, 0.028, 0.8]], skin, Vector3(x * 2.55, 1.65, 0.008))


## Pleated skirt, and a pallu over the left shoulder.
func _saree(cloth: Material) -> void:
	var edge := Kit.mat(Color(0.72, 0.52, 0.14), 0.7)
	Kit.tower(_trunk, [[0.06, 0.215, 0.19, 0, 0.8], [0.45, 0.19, 0.165, 0, 0.85], [0.8, 0.178, 0.135, 0, 0.85], [0.98, 0.155, 0.115, 0, 0.9]], cloth)
	Kit.tower(_trunk, [[0.05, 0.219, 0.194, 0, 0.8], [0.12, 0.216, 0.191, 0, 0.8]], edge)
	Kit.hull(_trunk, [[-0.012, 0.075, -0.52, 0, 0.3], [0.012, 0.075, -0.52, 0, 0.3]], cloth, Vector3(-0.02, 1.43, -0.128), Vector3(0, 0, 0.32))
	Kit.hull(_trunk, [[-0.012, 0.085, -0.72, 0, 0.3], [0.012, 0.085, -0.72, 0, 0.3]], cloth, Vector3(-0.1, 1.44, 0.125))
	Kit.hull(_trunk, [[-0.014, 0.087, -0.74, -0.68, 0.3], [0.014, 0.087, -0.74, -0.68, 0.3]], edge, Vector3(-0.1, 1.44, 0.125))


## Dyes the player's clothes and puts on or takes off extras.
func dress(color: Color, glasses: bool, turban: bool) -> void:
	own_cloth.albedo_color = color.lerp(Color(0.5, 0.47, 0.43), 0.15).darkened(0.05)
	for old in ["Glasses", "Turban"]:
		if face.has_node(old):
			face.get_node(old).free()
	if glasses:
		var g := _joint(face, Vector3.ZERO)
		g.name = "Glasses"
		var dark := Kit.mat(Color(0.01, 0.01, 0.012), 0.08, 0.5)
		for x in [-0.031, 0.031]:
			Kit.hull(g, [[-0.006, 0.026, -0.019, 0.017, 0.7], [0.006, 0.027, -0.019, 0.018, 0.7]], dark, Vector3(x, 1.66, -0.1))
			Kit.box(g, Vector3(0.005, 0.006, 0.1), Vector3(x * 2.4, 1.668, -0.05), dark)
		Kit.box(g, Vector3(0.02, 0.006, 0.006), Vector3(0, 1.666, -0.101), dark)
	if turban:
		var t := _joint(face, Vector3.ZERO)
		t.name = "Turban"
		var cloth := Kit.mat(Color(0.82, 0.3, 0.04), 0.9)
		for k in 4:  # wound layers
			var wide := 0.106 - absf(k - 1.2) * 0.008
			Kit.tower(t, [[-0.02, wide * 0.86, wide * 0.98, 0, 1], [0.0, wide, wide * 1.12, 0, 1], [0.02, wide * 0.86, wide * 0.98, 0, 1]], cloth, Vector3(0, 1.722 + k * 0.024, 0.008), Vector3(0.05 if k % 2 else -0.05, 0, 0.09 if k % 2 else -0.09))
		Kit.tower(t, [[1.77, 0.085, 0.095, 0.006, 1], [1.825, 0.05, 0.055, 0.006, 1]], cloth)
		Kit.hull(t, [[-0.01, 0.035, -0.3, 0, 0.3], [0.01, 0.035, -0.3, 0, 0.3]], cloth, Vector3(0.03, 1.74, 0.105), Vector3(0.1, 0, 0))


## Opens the mouth from 0 (closed) to 1 while a voice line plays.
func move_mouth(open: float) -> void:
	mouth.scale.y = 1.0 + open * 3.2


func _joint(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func animate(speed: float, on_floor: bool, delta: float) -> void:
	_phase += delta * (2.2 + speed * 1.45)
	var effort := clampf(speed / 7.0, 0.0, 1.0)
	var stride := (0.42 + effort * 0.45) * clampf(speed / 1.2, 0.0, 1.0)
	var ease_in := 1.0 - exp(-14.0 * delta)
	for i in 2:
		var p := _phase + PI * i
		var thigh := sin(p) * stride + effort * 0.12
		var knee := -(0.12 + stride * 1.25 * maxf(0.0, cos(p))) if speed > 0.1 else 0.0
		var arm := -sin(p) * stride * 0.85
		var elbow := 0.18 + effort * 1.15
		if not on_floor:
			thigh = 0.75 if i == 0 else 0.1
			knee = -0.9
			arm = 0.5
		legs[i].rotation = Vector3(lerpf(legs[i].rotation.x, thigh, ease_in), 0, 0)
		knees[i].rotation.x = lerpf(knees[i].rotation.x, knee, ease_in)
		arms[i].rotation = Vector3(lerpf(arms[i].rotation.x, arm, ease_in), 0, (0.1 if i == 1 else -0.1))
		elbows[i].rotation.x = lerpf(elbows[i].rotation.x, elbow, ease_in)
	_trunk.rotation.x = lerpf(_trunk.rotation.x, -effort * 0.12, ease_in)
	_trunk.position.y = absf(cos(_phase)) * stride * 0.03


func sit() -> void:
	for i in 2:
		var out := 0.22 if i == 1 else -0.22
		legs[i].rotation = Vector3(1.15, 0, out)
		knees[i].rotation.x = -1.35
		arms[i].rotation = Vector3(0.95, 0, out * 0.4)
		elbows[i].rotation.x = 0.35
	_trunk.rotation.x = -0.12
	_trunk.position.y = 0.0
