extends Node3D


func _on_death_zone_body_entered(body: Node3D) -> void:
	if body is AI:
		Global.player_died.emit()
