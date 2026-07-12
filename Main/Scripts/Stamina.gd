extends Node

signal stamina_changed(current, maximum)
signal exhausted
signal recovered

@export var max_stamina := 200.0
@export var regen_rate := 15.0
@export var regen_delay := 1.0

var stamina := max_stamina

var _delay := 0.0

func _process(delta):
	if _delay > 0:
		_delay -= delta
		return

	if stamina < max_stamina:
		stamina = min(max_stamina, stamina + regen_rate * delta)
		stamina_changed.emit(stamina, max_stamina)

		if stamina > 0:
			recovered.emit()

func consume(amount: float) -> bool:
	if stamina < amount:
		exhausted.emit()
		return false

	stamina -= amount
	_delay = regen_delay
	stamina_changed.emit(stamina, max_stamina)

	return true

func has(amount: float) -> bool:
	return stamina >= amount

func add(amount: float):
	stamina = min(max_stamina, stamina + amount)
	stamina_changed.emit(stamina, max_stamina)

func empty():
	stamina = 0
	stamina_changed.emit(stamina, max_stamina)

func reset_stamina() -> void:
	stamina = max_stamina
	_delay = 0.0
	stamina_changed.emit(stamina, max_stamina)
