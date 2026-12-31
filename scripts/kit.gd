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


static func scatter(parent: Node3D, shape: Mesh, material: Material, transforms: Array[Transform3D]) -> void:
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
