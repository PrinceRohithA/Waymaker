extends Node3D

# 1. PRELOAD SCENES (Prevents stuttering/lag during gameplay)
var safe_area_scene: PackedScene = preload("res://Main/safe_area.tscn")
var died_scene: PackedScene = preload("res://Main/you_died.tscn")
var encounter_scenes: Array[PackedScene] = [
	preload("res://Encounters/Encounter_1.tscn"),
	preload("res://Encounters/Encounter_2.tscn"),
	preload("res://Encounters/Encounter_3.tscn")
]

# --- BUILDING SETTINGS ---
@export var building_scenes: Array[PackedScene] = []
@export var building_platform_scene: PackedScene  

@export var road_width := 20.0        

# NEW: Independent controls for the Building and the Platform X-Axis!
# Tweak these in the Inspector until they line up perfectly with your road.
@export var building_margin := 5.0    
@export var platform_margin := 0.0

# We track left and right sides separately so they don't get out of sync!
var last_building_z_left: float = 0.0
var last_building_z_right: float = 0.0

var initial_encounter_count: int = 10
var last_safearea_position: Vector3 = Vector3(0, 0, 65)
var previous_encounter_position: Vector3 = Vector3.ZERO

@onready var encounters_container: Node3D = $Encounters
@onready var safe_areas_container: Node3D = $SafeAreas
@onready var buildings_container: Node3D = $Buildings 
@onready var player: AI = $AI

const DELETE_DISTANCE := 50.0

func _ready() -> void:
	Global.player_exited_timeslow_area.connect(_spawn_next_set)
	Global.player_died.connect(_on_player_died)
	
	# Generate the initial stretch of the level
	for i in range(initial_encounter_count):
		_spawn_next_set()

func _on_player_died():
	get_tree().call_deferred("change_scene_to_packed", died_scene)

func _process(_delta):
	Global.score += 0.1 * TimeManager.world_scale
	var player_z = player.global_position.z
	
	# Delete encounters behind the player
	for encounter in encounters_container.get_children():
		if encounter.global_position.z < player_z - DELETE_DISTANCE:
			encounter.queue_free()
	
	# Delete safe areas behind the player
	for _safe_area in safe_areas_container.get_children():
		if _safe_area.global_position.z < player_z - DELETE_DISTANCE:
			_safe_area.queue_free()
			
	# Delete buildings behind the player
	for building in buildings_container.get_children():
		if building.global_position.z < player_z - DELETE_DISTANCE:
			building.queue_free()

func _spawn_next_set():
	_spawn_encounters()
	_spawn_safearea()
	_spawn_buildings()

# ---------------------------------------------------------
# PROCEDURAL BUILDINGS (Zero Gaps via Scaled BoxShape3D)
# ---------------------------------------------------------
func _spawn_buildings() -> void:
	if building_scenes.is_empty(): 
		return
		
	var target_z = last_safearea_position.z + 20.0 
	var road_edge = (road_width / 2.0)
	
	# --- GENERATE LEFT SIDE ---
	while last_building_z_left < target_z:
		var building = building_scenes.pick_random().instantiate()
		buildings_container.add_child(building)
		
		# Z-Axis: Perfect Width Calculation
		var b_width = _get_building_width(building)
		if b_width <= 0.0: b_width = 10.0 # Safety fallback
		
		last_building_z_left += (b_width / 2.0)
		
		# X-Axis: Independent Margins for Platform and Building
		var building_pos = Vector3(-(road_edge + building_margin), 0, last_building_z_left)
		var platform_pos = Vector3(-(road_edge + platform_margin), 0, last_building_z_left)
		
		building.position = building_pos
		building.rotation.y = deg_to_rad(90)
		
		if building_platform_scene:
			var platform = building_platform_scene.instantiate()
			platform.position = platform_pos
			buildings_container.add_child(platform)
			
		last_building_z_left += (b_width / 2.0)

	# --- GENERATE RIGHT SIDE ---
	while last_building_z_right < target_z:
		var building = building_scenes.pick_random().instantiate()
		buildings_container.add_child(building)
		
		# Z-Axis: Perfect Width Calculation
		var b_width = _get_building_width(building)
		if b_width <= 0.0: b_width = 10.0
		
		last_building_z_right += (b_width / 2.0)
		
		# X-Axis: Independent Margins for Platform and Building
		var building_pos = Vector3(road_edge + building_margin, 0, last_building_z_right)
		var platform_pos = Vector3(road_edge + platform_margin, 0, last_building_z_right)
		
		building.position = building_pos
		building.rotation.y = deg_to_rad(-90)
		
		if building_platform_scene:
			var platform = building_platform_scene.instantiate()
			platform.position = platform_pos
			buildings_container.add_child(platform)
			
		last_building_z_right += (b_width / 2.0)


# ---------------------------------------------------------
# ACCURATE BOXSHAPE3D Z-AXIS CALCULATOR
# ---------------------------------------------------------
func _get_building_width(node: Node) -> float:
	var collision = _find_box_collision(node)
	
	if collision:
		var _global_scale = collision.global_transform.basis.get_scale()
		return collision.shape.size.x * _global_scale.x
		
	return 0.0

func _find_box_collision(node: Node) -> CollisionShape3D:
	if node is CollisionShape3D and node.shape is BoxShape3D:
		return node
		
	for child in node.get_children():
		var found = _find_box_collision(child)
		if found:
			return found
			
	return null


# ---------------------------------------------------------
# ENCOUNTERS & SAFE AREAS
# ---------------------------------------------------------
func _spawn_encounters() -> void:
	var no_of_encounters: int = randi_range(2, 3) 
	var chosen_scenes: Array[PackedScene] = []
	
	var valid_batch = false
	while not valid_batch:
		chosen_scenes.clear()
		var encounter_2_count = 0
		var contains_encounter_3 = false
		
		for i in range(no_of_encounters):
			var roll = encounter_scenes.pick_random()
			if "Encounter_2.tscn" in roll.resource_path:
				encounter_2_count += 1
			elif "Encounter_3.tscn" in roll.resource_path:
				contains_encounter_3 = true
				
			chosen_scenes.append(roll)
			
		if encounter_2_count > 1: continue 
		if no_of_encounters == 2 and encounter_2_count == 1 and contains_encounter_3: continue 
		valid_batch = true

	for i in range(no_of_encounters):
		var encounter_instance: Node3D = chosen_scenes[i].instantiate()
		if i == 0:
			encounter_instance.position = last_safearea_position + Vector3(0, 0, 21.5)
		else:
			encounter_instance.position = previous_encounter_position + Vector3(0, 0, 3.0)
			
		previous_encounter_position = encounter_instance.position
		encounters_container.add_child(encounter_instance)

func _spawn_safearea() -> void:
	var safearea_instance: Node3D = safe_area_scene.instantiate()
	safearea_instance.position = previous_encounter_position + Vector3(0, 0, 21.5)
	last_safearea_position = safearea_instance.position
	safe_areas_container.add_child(safearea_instance)
