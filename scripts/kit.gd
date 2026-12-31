extends RefCounted
## Small helpers for building original low-poly models in code.

static var _mats := {}


static func mat(color: Color, rough := 0.9, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var key := "%s/%s/%s/%s" % [color.to_html(), rough, metal, glow]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = rough
		m.metallic = metal
		if color.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = glow
		_mats[key] = m
	return _mats[key]


static func mesh(parent: Node3D, shape: Mesh, pos: Vector3, material: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = material
	node.position = pos
	node.rotation = rot
	# Hide small details far away; this keeps phones and browsers fast.
	var extent := shape.get_aabb().size.length()
	if extent < 4.0:
		node.visibility_range_end = 40.0 + extent * 25.0
	parent.add_child(node)
	return node


static func box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return mesh(parent, b, pos, material, rot)


static func cyl(parent: Node3D, top: float, bottom: float, height: float, pos: Vector3, material: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = 16
	c.rings = 1
	return mesh(parent, c, pos, material, rot)


static func ball(parent: Node3D, radius: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 16
	s.rings = 8
	return mesh(parent, s, pos, material)


static func solid(parent: Node3D, size: Vector3, pos: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	body.position = pos
	parent.add_child(body)
	return body


static func text(parent: Node3D, words: String, pos: Vector3, size := 64, color := Color.WHITE, yaw := 0.0, billboard := false) -> Label3D:
	var l := Label3D.new()
	l.text = words
	l.font_size = size
	l.pixel_size = 0.01
	l.modulate = color
	l.outline_size = 10
	l.position = pos
	l.rotation.y = yaw
	l.visibility_range_end = 140.0
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(l)
	return l


static func scatter(parent: Node3D, shape: Mesh, material: Material, transforms: Array[Transform3D], reach := 0.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = shape
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = material
	parent.add_child(node)
	if reach > 0.0:
		node.visibility_range_end = reach
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


# --- Textured materials ----------------------------------------------------

static func tex(title: String) -> Texture2D:
	for end in [".jpg", ".png"]:
		if ResourceLoader.exists("res://textures/" + title + end):
			return load("res://textures/" + title + end)
	return null


## Photo texture projected from world space, so walls of any size line up.
static func surface(title: String, tint := Color.WHITE, metres := 2.5, rough := 0.92) -> StandardMaterial3D:
	var key := "s/%s/%s/%s" % [title, tint.to_html(), metres]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex(title)
		m.albedo_color = tint
		m.roughness = rough
		m.metallic_specular = 0.3
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE / metres
		var normal := tex(title + "_n")
		if normal:
			m.normal_enabled = true
			m.normal_texture = normal
		_mats[key] = m
	return _mats[key]


static func ground(title: String, metres: float, tint := Color.WHITE, second := "", rough := 0.95) -> ShaderMaterial:
	var key := "g/%s/%s/%s/%s" % [title, metres, tint.to_html(), second]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/ground.gdshader")
		m.set_shader_parameter("tex", tex(title))
		m.set_shader_parameter("tex_n", tex(title + "_n") if tex(title + "_n") else tex("concrete_n"))
		m.set_shader_parameter("noise", tex("noise"))
		m.set_shader_parameter("scale", metres)
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("rough", rough)
		if second != "":
			m.set_shader_parameter("tex2", tex(second))
			m.set_shader_parameter("patches", 0.9)
		_mats[key] = m
	return _mats[key]


static func foliage(title: String, tint := Color.WHITE, sway := 0.06) -> ShaderMaterial:
	var key := "f/%s/%s" % [title, tint.to_html()]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/foliage.gdshader")
		m.set_shader_parameter("tex", tex(title))
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("sway", sway)
		_mats[key] = m
	return _mats[key]


# --- Smooth meshes ---------------------------------------------------------

static var _meshes := {}


## Rounded box running along Z. Sections: [z, half width, bottom y, top y, corner 0..1].
static func hull(parent: Node3D, sections: Array, material: Material, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var key := "h" + str(sections)
	if not _meshes.has(key):
		var rings: Array[PackedVector3Array] = []
		for s in sections:
			var ring := PackedVector3Array()
			for p in _rounded(s[1], (s[3] - s[2]) / 2.0, s[4]):
				ring.append(Vector3(p.x, p.y + (s[2] + s[3]) / 2.0, s[0]))
			rings.append(ring)
		_meshes[key] = loft(rings)
	return mesh(parent, _meshes[key], pos, material, rot)


## Rounded column along Y. Sections: [y, half width, half depth, z offset, corner 0..1].
static func tower(parent: Node3D, sections: Array, material: Material, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var key := "t" + str(sections)
	if not _meshes.has(key):
		var rings: Array[PackedVector3Array] = []
		for s in sections:
			var ring := PackedVector3Array()
			for p in _rounded(s[1], s[2], s[4]):
				ring.append(Vector3(p.x, s[0], p.y + s[3]))
			rings.append(ring)
		_meshes[key] = loft(rings)
	return mesh(parent, _meshes[key], pos, material, rot)


static func _rounded(hw: float, hh: float, corner: float) -> PackedVector2Array:
	var r := minf(hw, hh) * corner
	var out := PackedVector2Array()
	for q in 4:
		var center := Vector2((hw - r) * (1 if q in [0, 3] else -1), (hh - r) * (1 if q < 2 else -1))
		for k in 5:
			out.append(center + Vector2.from_angle((q + k / 4.0) * PI / 2.0) * r)
	return out


static func loft(rings: Array[PackedVector3Array]) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centers: Array[Vector3] = []
	for ring in rings:
		var c := Vector3.ZERO
		for p in ring:
			c += p
		centers.append(c / ring.size())
	st.set_smooth_group(1)
	for i in rings.size() - 1:
		var mid := (centers[i] + centers[i + 1]) / 2.0
		var n := rings[i].size()
		for k in n:
			var a := rings[i][k]
			var b := rings[i][(k + 1) % n]
			var c := rings[i + 1][k]
			var d := rings[i + 1][(k + 1) % n]
			_tri(st, a, b, c, mid)
			_tri(st, b, d, c, mid)
	st.set_smooth_group(2)
	for i in [0, rings.size() - 1]:
		var inside: Vector3 = centers[1] if i == 0 else centers[-2]
		for k in rings[i].size():
			_tri(st, centers[i], rings[i][k], rings[i][(k + 1) % rings[i].size()], inside)
	st.generate_normals()
	st.index()
	return st.commit()


## Adds a triangle facing away from `inside`.
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, inside: Vector3) -> void:
	var normal := (a - c).cross(a - b)
	if normal.length_squared() < 1e-14:
		return
	if normal.dot((a + b + c) / 3.0 - inside) < 0.0:
		var t := b
		b = c
		c = t
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


# --- Plants and buildings --------------------------------------------------

## Flat cards arranged as a leafy ball, a palm crown or a grass tuft.
static func cards(kind: String) -> ArrayMesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		"crown":
			for i in 46:
				var dir := Vector3(rng.randfn(), rng.randfn() * 0.8, rng.randfn()).normalized()
				var at := dir * Vector3(1.9, 1.45, 1.9) * rng.randf_range(0.55, 1.0)
				var face := (dir + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.45).normalized()
				var side := face.cross(Vector3.UP if absf(face.y) < 0.9 else Vector3.RIGHT).normalized()
				var up := side.cross(face)
				var shade := clampf(0.72 + at.y * 0.2 + rng.randf_range(-0.08, 0.08), 0.42, 1.05)
				_card(st, at, side * 0.95, up * 0.95, (dir + Vector3.UP * 0.5).normalized(), shade, shade, 1.0, 1.0)
		"palm":
			for i in 22:
				var turn := i * 2.4
				var lift := lerpf(-0.5, 1.1, i / 21.0)
				var out := Vector3(cos(turn) * cos(lift), sin(lift), sin(turn) * cos(lift))
				var side := out.cross(Vector3.UP).normalized()
				_card(st, out * 1.35, side * 0.95, out * 1.0, (out + Vector3.UP).normalized(), 0.6, 1.0, 0.3, 1.0)
		_:
			for i in 3:
				var side := Vector3(cos(i * PI / 3.0), 0, sin(i * PI / 3.0)) * 0.5
				_card(st, Vector3(0, 0.5, 0), side, Vector3(0, 0.5, 0), Vector3.UP, 0.62, 1.05, 0.0, 1.0)
	_meshes[kind] = st.commit()
	return _meshes[kind]


static func _card(st: SurfaceTool, at: Vector3, side: Vector3, up: Vector3, normal: Vector3, low: float, high: float, sway_low: float, sway_high: float) -> void:
	var corners := [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]
	for c in corners:
		var top: bool = c[1] > 0
		var s := high if top else low
		st.set_normal(normal)
		st.set_color(Color(s, s, s))
		st.set_uv(Vector2(0.5 + c[0] * 0.5, 0.0 if top else 1.0))
		st.set_uv2(Vector2(sway_high if top else sway_low, 0))
		st.add_vertex(at + side * c[0] + up * c[1])


## Four walls whose windows are never cut: one bay is 3.6 m wide and one floor 3.6 m high.
static func walls(parent: Node3D, size: Vector3, base: Vector3, material: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var floors := roundf(size.y / 3.6) * 0.5
	for side in 4:
		var out := Vector3(0, 0, 1).rotated(Vector3.UP, side * PI / 2)
		var right := Vector3(1, 0, 0).rotated(Vector3.UP, side * PI / 2)
		var wide := size.x if side % 2 == 0 else size.z
		var deep := size.z if side % 2 == 0 else size.x
		var bays := roundf(wide / 3.6) * 0.5
		for c in [[-1, 0], [1, 1], [1, 0], [-1, 0], [-1, 1], [1, 1]]:
			st.set_normal(out)
			st.set_uv(Vector2((c[0] * 0.5 + 0.5) * bays, (1 - c[1]) * floors))
			st.add_vertex(out * deep / 2.0 + right * c[0] * wide / 2.0 + Vector3(0, c[1] * size.y, 0))
	mesh(parent, st.commit(), base, material)


static func painted(title: String, tint: Color, repeat := Vector3.ONE) -> StandardMaterial3D:
	var key := "p/%s/%s/%s" % [title, tint.to_html(), repeat]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex(title)
		m.albedo_color = tint
		m.uv1_scale = repeat
		m.roughness = 0.85
		m.metallic_specular = 0.35
		_mats[key] = m
	return _mats[key]


## Joins the direct mesh children of a node that share a material, which cuts draw
## calls a lot. With a cell size, far-apart objects stay in separate pieces.
static func merge(parent: Node3D, cell := 0.0) -> void:
	var groups := {}
	for node in parent.get_children():
		if not (node is MeshInstance3D) or node.get_child_count() > 0:
			continue
		var extent: float = node.mesh.get_aabb().size.length()
		if cell > 0.0 and extent > 45.0:
			continue
		var key := [node.material_override, node.cast_shadow]
		if cell > 0.0:
			key.append_array([floorf(node.position.x / cell), floorf(node.position.z / cell), extent < 4.0])
		if not groups.has(key):
			groups[key] = []
		groups[key].append(node)
	for key in groups:
		var nodes: Array = groups[key]
		if nodes.size() < 2:
			continue
		var st := SurfaceTool.new()
		for node in nodes:
			for s in node.mesh.get_surface_count():
				st.append_from(node.mesh, s, node.transform)
			node.free()
		var joined := MeshInstance3D.new()
		joined.mesh = st.commit()
		joined.material_override = key[0]
		joined.cast_shadow = key[1]
		if cell > 0.0:
			if key[4]:
				joined.visibility_range_end = 130.0
		elif joined.mesh.get_aabb().size.length() < 1.6:
			joined.visibility_range_end = 90.0
		parent.add_child(joined)
