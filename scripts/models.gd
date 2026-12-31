extends RefCounted
## Vehicle bodies shared by the player's vehicles and the traffic.

const Kit = preload("res://scripts/kit.gd")


static func paint(c: Color) -> StandardMaterial3D:
	return Kit.mat(c, 0.28, 0.4)


## Tyre with a bevelled edge, rim and five spokes. The axle runs along X.
static func wheel(parent: Node3D, pos: Vector3, r: float, w: float, thin := false) -> void:
	var lie := Vector3(0, 0, PI / 2)
	var rubber := Kit.mat(Color(0.05, 0.05, 0.055), 0.85)
	var steel := Kit.mat(Color(0.62, 0.63, 0.66), 0.3, 0.75)
	if thin:  # motorcycle: open spokes
		var ring := TorusMesh.new()
		ring.outer_radius = r
		ring.inner_radius = r - w * 0.9
		ring.rings = 28
		ring.ring_segments = 10
		Kit.mesh(parent, ring, pos, rubber, lie)
		var rim := TorusMesh.new()
		rim.outer_radius = r - w * 0.75
		rim.inner_radius = r - w * 1.05
		rim.rings = 28
		rim.ring_segments = 6
		Kit.mesh(parent, rim, pos, steel, lie)
		Kit.cyl(parent, 0.06, 0.06, w * 1.3, pos, steel, lie)
		for k in 6:
			Kit.box(parent, Vector3(0.012, r * 1.7, 0.014), pos, steel, Vector3(k * PI / 6, 0, 0))
		return
	Kit.tower(parent, [[-w / 2, r * 0.84, r * 0.84, 0, 1], [-w * 0.36, r, r, 0, 1], [w * 0.36, r, r, 0, 1], [w / 2, r * 0.84, r * 0.84, 0, 1]], rubber, pos, lie)
	Kit.cyl(parent, r * 0.64, r * 0.64, w + 0.012, pos, Kit.mat(Color(0.12, 0.12, 0.13), 0.5, 0.5), lie)
	for k in 5:
		Kit.box(parent, Vector3(w + 0.035, r * 0.62, r * 0.17), pos + Vector3(0, r * 0.31, 0).rotated(Vector3.RIGHT, k * TAU / 5), steel, Vector3(k * TAU / 5, 0, 0))
	Kit.cyl(parent, r * 0.17, r * 0.17, w + 0.05, pos, steel, lie)


static func arch(parent: Node3D, x: float, y: float, z: float, r: float) -> void:
	Kit.cyl(parent, r, r, 0.06, Vector3(x, y, z), Kit.mat(Color(0.04, 0.04, 0.045)), Vector3(0, 0, PI / 2))


## Hatchback, sedan or SUV body. Returns nothing; brake lights use `tail`.
static func car(b: Node3D, l: float, w: float, h: float, colour: Material, tail: Material, suv := false) -> void:
	var glass := Kit.mat(Color(0.05, 0.07, 0.08), 0.06, 0.5)
	var dark := Kit.mat(Color(0.07, 0.07, 0.075), 0.7)
	var chrome := Kit.mat(Color(0.75, 0.76, 0.78), 0.15, 0.9)
	var f := l / 2.0
	var hw := w / 2.0
	var low := 0.42 if suv else 0.3
	var belt := h * (0.63 if suv else 0.62)
	var hood := belt - (0.05 if suv else 0.13)
	var screen := -f * 0.36
	Kit.hull(b, [[-f, hw * 0.8, low + 0.1, hood - 0.22, 0.5], [-f + 0.1, hw * 0.93, low, hood - 0.09, 0.45], [-f + 0.35, hw * 0.98, low, hood - 0.03, 0.35],
		[screen, hw, low, belt - 0.02, 0.3], [0, hw, low, belt, 0.28], [f - 0.4, hw * 0.99, low, belt, 0.32], [f - 0.1, hw * 0.93, low + 0.03, belt - 0.06, 0.4], [f, hw * 0.84, low + 0.12, belt - 0.2, 0.5]], colour)
	# Cabin: glass first, then roof and pillars in body colour.
	var back := f * (0.93 if suv else 0.8)
	var roof_front := screen + (0.55 if suv else 0.75)
	var roof_back := back - (0.14 if suv else 0.5)
	var y0 := belt - 0.06
	var y1 := h - 0.07
	Kit.tower(b, [[y0, hw * 0.93, (back - screen) / 2, (back + screen) / 2, 0.09], [y1, hw * 0.76, (roof_back - roof_front) / 2, (roof_back + roof_front) / 2, 0.1]], glass)
	Kit.tower(b, [[y1 - 0.03, hw * 0.785, (roof_back - roof_front) / 2 + 0.05, (roof_back + roof_front) / 2, 0.35], [h - 0.02, hw * 0.74, (roof_back - roof_front) / 2, (roof_back + roof_front) / 2, 0.45], [h, hw * 0.6, (roof_back - roof_front) / 2 - 0.12, (roof_back + roof_front) / 2, 0.5]], colour)
	var tilt := atan2(hw * 0.17, y1 - y0)
	for side in [-1, 1]:
		var x: float = side * hw
		for p in [[screen, roof_front], [(screen + back) / 2 + 0.05, (screen + back) / 2 + 0.05], [back - 0.2, roof_back - 0.06]]:
			var rise := Vector3(-side * hw * 0.17, y1 - y0, p[1] - p[0])
			Kit.box(b, Vector3(0.06, rise.length(), 0.09), Vector3(x * 0.835, (y0 + y1) / 2, (p[0] + p[1]) / 2), colour, Vector3(atan2(p[1] - p[0], y1 - y0), 0, side * tilt))
		for z in [screen + 0.28, (screen + back) / 2 + 0.05, back - 0.55]:
			Kit.box(b, Vector3(0.012, (belt - low) * 0.8, 0.014), Vector3(x * 1.0, (belt + low) / 2 + 0.02, z), dark)
		for z in [0.1, back * 0.55]:
			Kit.box(b, Vector3(0.035, 0.03, 0.17), Vector3(x * 1.005, belt - 0.13, z - 0.15), chrome)
		Kit.box(b, Vector3(0.05, 0.12, l * 0.52), Vector3(x * 0.99, low + 0.07, 0), dark)
		Kit.hull(b, [[-0.06, 0.1, -0.07, 0.07, 0.6], [0.05, 0.08, -0.05, 0.05, 0.6]], colour, Vector3(x * 1.1, belt + 0.06, screen + 0.3))
		Kit.hull(b, [[-0.05, 0.13, -0.07, 0.06, 0.8], [0.1, 0.17, -0.09, 0.08, 0.6]], Kit.mat(Color(0.93, 0.95, 1.0), 0.05, 0.1, 0.35), Vector3(side * hw * 0.7, hood - 0.2, -f + 0.03))
		Kit.hull(b, [[-0.1, 0.13, -0.14, 0.12, 0.4], [0.05, 0.1, -0.11, 0.09, 0.5]], tail, Vector3(side * hw * 0.76, belt - 0.2, f - 0.03))
		for z in [-l * 0.31, l * 0.31]:
			arch(b, x * 0.985, low + (0.0 if suv else 0.02), z, 0.45 if suv else 0.36)
	Kit.hull(b, [[-0.04, hw * 0.42, -0.1, 0.09, 0.4], [0.08, hw * 0.46, -0.12, 0.11, 0.4]], dark, Vector3(0, hood - 0.24, -f + 0.0))
	for k in 3:
		Kit.box(b, Vector3(hw * 0.78, 0.014, 0.02), Vector3(0, hood - 0.29 + k * 0.05, -f - 0.045), chrome)
	for z in [-f - 0.02, f + 0.02]:
		Kit.hull(b, [[-0.09, hw * 0.88, -0.1, 0.1, 0.6], [0.09, hw * 0.88, -0.1, 0.1, 0.6]], dark if suv else colour, Vector3(0, low + 0.08, z))
		Kit.box(b, Vector3(0.5, 0.12, 0.02), Vector3(0, low + 0.12, z + signf(z) * 0.1), Kit.mat(Color(0.93, 0.93, 0.88)))
	Kit.box(b, Vector3(w * 0.8, 0.12, l * 0.86), Vector3(0, low + 0.02, 0), dark)


static func auto(b: Node3D) -> void:
	var green := Kit.mat(Color(0.05, 0.3, 0.13), 0.35, 0.2)
	var yellow := Kit.mat(Color(0.86, 0.62, 0.06), 0.8)
	var dark := Kit.mat(Color(0.07, 0.07, 0.075), 0.7)
	Kit.hull(b, [[-1.38, 0.18, 0.45, 0.95, 0.8], [-1.2, 0.34, 0.36, 1.05, 0.7], [-0.75, 0.6, 0.3, 1.1, 0.4], [-0.68, 0.64, 0.3, 0.5, 0.3], [0.2, 0.66, 0.3, 0.52, 0.3], [0.3, 0.68, 0.3, 1.0, 0.3], [1.25, 0.66, 0.34, 1.0, 0.35], [1.4, 0.58, 0.42, 0.9, 0.5]], green)
	Kit.hull(b, [[-0.95, 0.52, 1.62, 1.72, 0.6], [-0.7, 0.62, 1.6, 1.84, 0.6], [0.4, 0.66, 1.58, 1.88, 0.6], [1.15, 0.64, 1.5, 1.82, 0.6], [1.38, 0.56, 1.4, 1.66, 0.6]], yellow)
	Kit.hull(b, [[1.2, 0.64, 0.95, 1.6, 0.2], [1.33, 0.6, 0.95, 1.55, 0.3]], yellow)
	Kit.box(b, Vector3(1.0, 0.6, 0.03), Vector3(0, 1.36, -0.86), Kit.mat(Color(0.5, 0.6, 0.62, 0.35), 0.05), Vector3(0.18, 0, 0))
	for x in [-0.56, 0.56]:
		Kit.cyl(b, 0.02, 0.02, 0.66, Vector3(x, 1.35, -0.82), dark, Vector3(0.18, 0, 0))
		Kit.cyl(b, 0.02, 0.02, 1.15, Vector3(x * 1.1, 1.08, 0.25), dark)
	Kit.hull(b, [[0.55, 0.56, 0.75, 0.95, 0.5], [1.0, 0.56, 0.75, 0.95, 0.5], [1.05, 0.56, 0.8, 1.4, 0.4], [1.15, 0.56, 0.8, 1.4, 0.4]], dark)
	Kit.ball(b, 0.09, Vector3(0, 0.92, -1.35), Kit.mat(Color(0.93, 0.95, 1.0), 0.05, 0.1, 0.4))
	# Driver.
	Kit.tower(b, [[0.6, 0.17, 0.13, 0, 0.8], [1.1, 0.2, 0.13, 0, 0.8], [1.2, 0.07, 0.07, 0, 1]], Kit.mat(Color(0.45, 0.42, 0.3)), Vector3(0, 0.1, -0.25))
	Kit.ball(b, 0.11, Vector3(0, 1.42, -0.27), Kit.mat(Color(0.42, 0.27, 0.18)))


static func bus(b: Node3D) -> void:
	var body := Kit.mat(Color(0.62, 0.2, 0.08), 0.4, 0.15)
	var cream := Kit.mat(Color(0.82, 0.76, 0.6), 0.45, 0.1)
	var glass := Kit.mat(Color(0.05, 0.07, 0.08), 0.08, 0.5)
	var dark := Kit.mat(Color(0.07, 0.07, 0.075), 0.7)
	Kit.hull(b, [[-4.5, 1.08, 0.5, 2.75, 0.25], [-4.35, 1.19, 0.42, 2.92, 0.2], [4.35, 1.19, 0.42, 2.92, 0.2], [4.5, 1.1, 0.5, 2.8, 0.25]], cream)
	Kit.hull(b, [[-4.4, 1.205, 0.44, 1.42, 0.08], [4.4, 1.205, 0.44, 1.42, 0.08]], body)
	Kit.box(b, Vector3(2.42, 0.07, 8.6), Vector3(0, 1.5, 0), Kit.mat(Color(0.75, 0.6, 0.1)))
	for side in [-1, 1]:
		Kit.box(b, Vector3(0.03, 0.75, 7.9), Vector3(side * 1.19, 2.02, 0.1), glass)
		for k in 8:
			Kit.box(b, Vector3(0.05, 0.78, 0.07), Vector3(side * 1.195, 2.02, -3.4 + k * 1.05), cream)
			Kit.box(b, Vector3(0.05, 0.02, 0.98), Vector3(side * 1.2, 1.85, -3.4 + k * 1.05 + 0.5), dark)
		Kit.box(b, Vector3(0.06, 0.35, 0.14), Vector3(side * 1.38, 2.1, -4.4), dark)
	Kit.box(b, Vector3(2.0, 1.0, 0.05), Vector3(0, 1.95, -4.47), glass)
	Kit.box(b, Vector3(1.7, 0.6, 0.05), Vector3(0, 2.1, 4.48), glass)
	Kit.box(b, Vector3(1.2, 0.35, 0.05), Vector3(0, 0.95, -4.44), dark)
	Kit.box(b, Vector3(2.35, 0.22, 0.2), Vector3(0, 0.5, -4.5), dark)
	for x in [-0.95, 0.95]:  # roof luggage rails
		Kit.box(b, Vector3(0.04, 0.22, 6.0), Vector3(x, 3.02, 0.6), dark)
	for k in 4:
		Kit.hull(b, [[-0.45, 0.5, 0, 0.42, 0.4], [0.45, 0.45, 0, 0.36, 0.4]], Kit.mat([Color(0.35, 0.3, 0.25), Color(0.2, 0.3, 0.4), Color(0.5, 0.42, 0.25), Color(0.4, 0.15, 0.12)][k]), Vector3(-0.3 + (k % 2) * 0.6, 2.92, -1.6 + k * 1.3))
	Kit.text(b, "ARA - PATNA", Vector3(0, 2.62, -4.53), 34, Color(1, 0.85, 0.3), PI)


static func truck(b: Node3D) -> void:
	var cab := Kit.mat(Color(0.78, 0.36, 0.05), 0.4, 0.15)
	var dark := Kit.mat(Color(0.07, 0.07, 0.075), 0.7)
	Kit.hull(b, [[-3.5, 1.0, 0.6, 2.15, 0.2], [-3.4, 1.12, 0.55, 2.3, 0.18], [-3.25, 1.13, 0.55, 2.45, 0.18], [-1.95, 1.13, 0.55, 2.5, 0.15], [-1.85, 1.08, 0.6, 2.45, 0.2]], cab)
	Kit.box(b, Vector3(1.95, 0.75, 0.05), Vector3(0, 1.9, -3.43), Kit.mat(Color(0.05, 0.07, 0.08), 0.06, 0.5), Vector3(0.05, 0, 0))
	Kit.box(b, Vector3(2.29, 0.55, 0.75), Vector3(0, 1.95, -2.75), Kit.mat(Color(0.05, 0.07, 0.08), 0.06, 0.5))
	Kit.box(b, Vector3(1.3, 0.5, 0.05), Vector3(0, 1.1, -3.5), dark)
	Kit.hull(b, [[-0.3, 1.05, 0, 0.35, 0.5], [0.3, 1.0, 0, 0.45, 0.4]], Kit.mat(Color(0.7, 0.1, 0.08)), Vector3(0, 2.42, -2.9))
	for x in [-1.12, 1.12]:
		Kit.box(b, Vector3(0.07, 1.25, 5.1), Vector3(x, 1.65, 0.9), Kit.mat(Color(0.33, 0.19, 0.11), 0.85))
		for k in 7:
			Kit.box(b, Vector3(0.1, 1.35, 0.08), Vector3(x * 1.02, 1.65, -1.6 + k * 0.83), Kit.mat(Color(0.7, 0.5, 0.08)))
		Kit.box(b, Vector3(0.1, 0.12, 5.1), Vector3(x * 1.02, 1.6, 0.9), Kit.mat(Color(0.1, 0.35, 0.2)))
	Kit.box(b, Vector3(2.2, 1.3, 0.07), Vector3(0, 1.65, 3.46), Kit.mat(Color(0.33, 0.19, 0.11), 0.85))
	Kit.box(b, Vector3(2.2, 0.25, 5.2), Vector3(0, 0.95, 0.9), dark)
	Kit.hull(b, [[-1.6, 0.9, 1.2, 2.35, 0.5], [0.3, 1.05, 1.2, 2.75, 0.6], [2.2, 1.05, 1.2, 2.7, 0.6], [3.35, 0.95, 1.2, 2.35, 0.5]], Kit.mat(Color(0.62, 0.5, 0.3), 1.0))
	Kit.text(b, "HORN OK PLEASE", Vector3(0, 1.7, 3.52), 22, Color(1, 0.85, 0.3))
