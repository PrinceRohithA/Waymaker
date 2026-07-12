class_name PathCommand
extends RefCounted

enum Type { WALK, JUMP, DROP, GOAL }

var position: Vector3
var type: Type

func _init(pos: Vector3, cmd_type: Type = Type.WALK):
	position = pos
	type = cmd_type
