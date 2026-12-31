extends "res://scripts/world.gd"
## A dark buffalo, made from the cow model.


func _ready() -> void:
	_cow(Vector3(1, 0, 0))
	var hide := Kit.mat(Color(0.075, 0.07, 0.07), 0.75)
	for part in get_children():
		if part is StaticBody3D:
			part.free()
		else:
			part.material_override = hide
	Kit.merge(self)
	for part in get_children():
		part.position.x -= 1.0
	scale = Vector3.ONE * 1.15
