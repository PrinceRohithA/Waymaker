extends Node3D


var platform_scene: PackedScene = preload("res://Props/Platform.tscn")

var min_x_pos: float = -4.0
var max_x_pos: float = 4.0

var first_platform_pos: Vector3 = Vector3(randf_range(min_x_pos, max_x_pos), 1.5, 1)
var second_platform_pos: Vector3 = Vector3(randf_range(min_x_pos, max_x_pos), 2, -0.75)

var min_size: float = 0.5
var max_size: float = 1

func _ready() -> void:
	_helper(first_platform_pos)
	_helper(second_platform_pos)

func _helper(pos: Vector3):
	var platform: Prop = platform_scene.instantiate()
	platform.init(randf_range(min_size, max_size))
	platform.position = pos
	add_child(platform)

func _on_death_zone_body_entered(body: Node3D) -> void:
	if body is AI:
		Global.player_died.emit()
