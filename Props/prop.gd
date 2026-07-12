extends RigidBody3D
class_name Prop


func init(_scale: float) -> void:
	for i in get_children():
		if i.has_meta("scale"):
			i.scale = _scale
