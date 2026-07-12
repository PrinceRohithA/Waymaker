extends Node

enum GameMode { PATH, MANIPULATION, OTHER }
var current_mode: GameMode = GameMode.MANIPULATION

# STRUCT: { "points": Array[Vector3], "progress": int }
var strokes: Array[Dictionary] = [] 
var jumps: Array[Vector3] = []  

signal mode_changed(new_mode)
signal visuals_need_update

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_mode"):
		
		if current_mode == GameMode.MANIPULATION:
			current_mode = GameMode.PATH
			mode_changed.emit(current_mode)
			print("Switched to: PATH MODE")
		else:
			current_mode = GameMode.MANIPULATION
			mode_changed.emit(current_mode)
			print("Switched to: MANIPULATION MODE")
			
		get_viewport().set_input_as_handled()

func set_mode(new_mode: GameMode) -> void:
	if current_mode != new_mode:
		current_mode = new_mode
		mode_changed.emit(current_mode)

func notify_update() -> void:
	visuals_need_update.emit()

func clear_all() -> void:
	strokes.clear()
	jumps.clear()
	set_mode(GameMode.MANIPULATION)
	notify_update()
