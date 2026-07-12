extends Control

@onready var loading: Label = $MarginContainer/Loading
@onready var menu_container: MarginContainer = $MarginContainer2
@onready var tab_container: TabContainer = $MarginContainer/TabContainer

const SCENE_PATH := "res://Main/Main.tscn"

func _on_texture_button_pressed() -> void:
	menu_container.visible = false
	tab_container.visible = true

func _process(_delta: float) -> void:
	var progress := []
	var status := ResourceLoader.load_threaded_get_status(SCENE_PATH, progress)

	if status == ResourceLoader.THREAD_LOAD_LOADED:
		var scene: PackedScene = ResourceLoader.load_threaded_get(SCENE_PATH)
		get_tree().change_scene_to_packed(scene)


func _on_button_pressed() -> void:
	tab_container.current_tab = 1


func _on_button_2_pressed() -> void:
	tab_container.current_tab = 2


func _on_button_3_pressed() -> void:
	tab_container.current_tab = 3


func _on_start_pressed() -> void:
	tab_container.visible = false
	loading.visible = true
	ResourceLoader.load_threaded_request(SCENE_PATH)
	set_process(true)
