extends CanvasLayer


@onready var color_rect: ColorRect = $ColorRect
@onready var mode_label: Label = $MarginContainer/Control/HBoxContainer/Mode
@onready var score: Label = $MarginContainer/Control/VBoxContainer/Score
@onready var stamina: Label = $MarginContainer/Control/VBoxContainer/Stamina
@onready var no_stamina: Label = $MarginContainer/NoStamina

func _ready() -> void:
	GameManager.mode_changed.connect(_on_mode_changed)
	Global.player_entered_timeslow_area.connect(_on_player_entered_slowtime_area)
	Global.player_exited_timeslow_area.connect(_on_player_exited_slowtime_area)

func _process(_delta: float) -> void:
	score.text = "Score: " + str(int(Global.score))
	stamina.text = "Stamina: " + str(int(StaminaManager.stamina)) 
	no_stamina.visible = not StaminaManager.has(1.0)

func _on_mode_changed(newmode: GameManager.GameMode) -> void:
	if newmode == GameManager.GameMode.MANIPULATION:
		mode_label.text = "Mode: Manipulation"
	elif newmode == GameManager.GameMode.PATH:
		mode_label.text = "Mode: Path"

func _on_player_entered_slowtime_area():
	color_rect.visible = true

func _on_player_exited_slowtime_area():
	color_rect.visible = false
