extends Node

var hovered_object: Prop = null
var selected_object: Prop = null

@export var follow_speed := 15.0
@export var rotate_speed := 300.0

# --- STAMINA COSTS ---
@export var lift_stamina_cost := 20.0                 # Flat cost just to pick it up initially
@export var hold_stamina_drain_per_second := 15.0     # Drains continuously while holding
@export var rotate_stamina_cost_per_second := 30.0    # Extra drain while spinning it

var drag_height := 0.0

@onready var camera := get_viewport().get_camera_3d()

# --- TIMESLOW TRACKER ---
var in_timeslow_area: bool = false 

func _ready():
	# Connect to Global signals to track when we are allowed to manipulate things
	Global.player_entered_timeslow_area.connect(_on_timeslow_entered)
	Global.player_exited_timeslow_area.connect(_on_timeslow_exited)

func _on_timeslow_entered():
	in_timeslow_area = true

func _on_timeslow_exited():
	in_timeslow_area = false
	# If we leave the area while holding something, force drop it immediately!
	if selected_object != null:
		selected_object.freeze = false
		selected_object = null
	hovered_object = null

func _physics_process(delta):
	# -------------------------
	# Check Global Game Mode & Timeslow Area
	# -------------------------
	# If we are NOT in the timeslow area, or NOT in Manipulation mode, shut this script down!
	if not in_timeslow_area or GameManager.current_mode != GameManager.GameMode.MANIPULATION:
		if selected_object != null:
			selected_object.freeze = false
			selected_object = null
		return 

	# -------------------------
	# Hover Detection
	# -------------------------
	if selected_object == null:
		var mouse = get_viewport().get_mouse_position()

		var from = camera.project_ray_origin(mouse)
		var to = from + camera.project_ray_normal(mouse) * 1000.0

		var query = PhysicsRayQueryParameters3D.create(from, to)
		query.collide_with_bodies = true
		query.collide_with_areas = false

		var result = get_parent().get_world_3d().direct_space_state.intersect_ray(query)

		if result:
			if result.collider is Prop:
				hovered_object = result.collider
			else:
				hovered_object = null
		else:
			hovered_object = null


	# -------------------------
	# Pick Up / Drop (Press and Hold)
	# -------------------------
	var just_lifted = false 
	
	if Input.is_action_just_pressed("left_mouse"):
		if selected_object == null and hovered_object != null:
			if _grace_consume(lift_stamina_cost):
				selected_object = hovered_object
				selected_object.freeze = true
				drag_height = selected_object.global_position.y
				just_lifted = true
			
	elif Input.is_action_just_released("left_mouse"):
		if selected_object != null:
			selected_object.freeze = false
			selected_object = null


	# -------------------------
	# Move Object & DRAIN STAMINA
	# -------------------------
	if selected_object != null:
		if not just_lifted:
			if not _grace_consume(hold_stamina_drain_per_second * delta):
				selected_object.freeze = false
				selected_object = null
				return

		var mouse = get_viewport().get_mouse_position()
		var from = camera.project_ray_origin(mouse)
		var dir = camera.project_ray_normal(mouse)
		var plane = Plane(Vector3.UP, drag_height)
		var hit = plane.intersects_ray(from, dir)

		if hit != null:
			selected_object.global_position = selected_object.global_position.lerp(
				hit,
				follow_speed * delta
			)

		var rotating_left = Input.is_action_pressed("rotate_left")
		var rotating_right = Input.is_action_pressed("rotate_right")
		
		if rotating_left or rotating_right:
			if not _grace_consume(rotate_stamina_cost_per_second * delta):
				selected_object.freeze = false
				selected_object = null
				return
				
			if rotating_left:
				selected_object.rotate_y(deg_to_rad(rotate_speed * delta))
			if rotating_right:
				selected_object.rotate_y(deg_to_rad(-rotate_speed * delta))


# ==========================================
# HELPER: The "Grace" Stamina Drain
# ==========================================
func _grace_consume(amount: float) -> bool:
	if StaminaManager.has(amount):
		return StaminaManager.consume(amount)
	elif StaminaManager.stamina > 0.0:
		return StaminaManager.consume(StaminaManager.stamina)
	return false
