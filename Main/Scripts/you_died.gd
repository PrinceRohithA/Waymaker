extends Control


var game_scene: PackedScene = load("res://Main/Main.tscn")
@onready var score: Label = $VBoxContainer/Score

func _ready() -> void:
	score.text = "Score: " + str(int(Global.score))

func _on_button_pressed() -> void:
	Global.score = 0
	GameManager.clear_all()
	StaminaManager.reset_stamina()
	get_tree().change_scene_to_packed(game_scene)
