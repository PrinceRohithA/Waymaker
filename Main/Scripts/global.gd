extends Node

@warning_ignore_start("unused_signal")
signal player_entered_timeslow_area()
signal player_exited_timeslow_area()
signal mouse_entered(object: Node3D)
signal mouse_exited(object: Node3D)
signal player_died()

var score: float = 0
