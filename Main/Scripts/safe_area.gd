extends Node3D


var path_state_time_scale := 0.5
var normal_state_time_scale := 1.0

func _on_time_slow_start_body_entered(body: Node3D) -> void:
	if body is AI:
		Global.player_entered_timeslow_area.emit()
		TimeManager.world_scale = path_state_time_scale


func _on_time_slow_stop_body_entered(body: Node3D) -> void:
	if body is AI:
		Global.player_exited_timeslow_area.emit()
		TimeManager.world_scale = normal_state_time_scale
		path_state_time_scale += 0.1
		normal_state_time_scale += 0.2
