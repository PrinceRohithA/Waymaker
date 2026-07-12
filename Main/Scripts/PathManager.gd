extends Node3D

const SAMPLE_DISTANCE: float = 0.2
var is_dragging: bool = false

@onready var path_mesh: MeshInstance3D = $PathMesh
var marker_container: Node3D

var jump_mesh: SphereMesh = SphereMesh.new()
var jump_mat: StandardMaterial3D = StandardMaterial3D.new()

# --- STAMINA COSTS ---
var jump_cost := 25.0
var line_cost_per_point := 2.0

# --- TIMESLOW TRACKER ---
var in_timeslow_area: bool = false 

func _ready():
	if not path_mesh.mesh is ImmediateMesh:
		path_mesh.mesh = ImmediateMesh.new()
	marker_container = Node3D.new()
	add_child(marker_container)
	
	jump_mesh.radius = 0.25
	jump_mesh.height = 0.5
	jump_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	jump_mat.albedo_color = Color("32cd32")
	jump_mat.no_depth_test = true 
	
	GameManager.visuals_need_update.connect(_draw_path_visuals)
	
	# Connect to Global signals
	Global.player_entered_timeslow_area.connect(_on_timeslow_entered)
	Global.player_exited_timeslow_area.connect(_on_timeslow_exited)

func _on_timeslow_entered():
	in_timeslow_area = true

func _on_timeslow_exited():
	in_timeslow_area = false
	# Cancel drawing immediately if the player is dragged out of the zone mid-draw
	is_dragging = false 

func _process(delta):
	if GameManager.current_mode != GameManager.GameMode.PATH:
		is_dragging = false
			
	for marker in marker_container.get_children():
		marker.rotate_y(delta * 3.0) 

func _unhandled_input(event):
	# If NOT in the timeslow area, or NOT in path mode, ignore all mouse clicks!
	if not in_timeslow_area or GameManager.current_mode != GameManager.GameMode.PATH: 
		return 

	if event is InputEventMouseButton:
		var world_pos = _get_ground_position(event.position)
		if world_pos == Vector3.INF: return
		
		# LEFT CLICK = NEW WALK LINE
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.is_pressed():
				if StaminaManager.stamina > 0.0:
					is_dragging = true
					GameManager.strokes.append({"points": [world_pos], "progress": 0})
					GameManager.notify_update()
				
			elif event.is_released():
				is_dragging = false
				if GameManager.strokes.size() > 0:
					var pts = GameManager.strokes.back().points
					if pts.is_empty() or pts.back().distance_to(world_pos) >= SAMPLE_DISTANCE:
						if _grace_consume(line_cost_per_point):
							pts.append(world_pos)
							GameManager.notify_update()
			get_viewport().set_input_as_handled()
			
		# RIGHT CLICK = INDEPENDENT JUMP CIRCLE
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.is_pressed():
			if _grace_consume(jump_cost):
				GameManager.jumps.append(world_pos)
				GameManager.notify_update()
			get_viewport().set_input_as_handled()

	if event is InputEventMouseMotion and is_dragging:
		var world_pos = _get_ground_position(event.position)
		if world_pos != Vector3.INF and GameManager.strokes.size() > 0:
			var pts = GameManager.strokes.back().points
			if pts.is_empty() or pts.back().distance_to(world_pos) >= SAMPLE_DISTANCE:
				if _grace_consume(line_cost_per_point):
					pts.append(world_pos)
					GameManager.notify_update()
				else:
					is_dragging = false # Ran out of stamina, force stop drawing
		get_viewport().set_input_as_handled()
		
	if event.is_action_pressed("ui_text_backspace"):
		GameManager.clear_all()


func _draw_path_visuals():
	var mesh = path_mesh.mesh as ImmediateMesh
	mesh.clear_surfaces()
	
	for child in marker_container.get_children(): 
		marker_container.remove_child(child)
		child.queue_free() 
	
	for stroke in GameManager.strokes:
		var pts = stroke.points
		var start_idx = stroke.progress
		
		if pts.size() - start_idx < 2: 
			continue 
			
		mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
		mesh.surface_set_color(Color("00bfff"))
		for i in range(start_idx, pts.size()):
			mesh.surface_add_vertex(pts[i] + Vector3(0, 0.1, 0))
		mesh.surface_end()

	for jp in GameManager.jumps:
		_spawn_jump_circle(jp)

func _spawn_jump_circle(pos: Vector3):
	var marker = MeshInstance3D.new()
	marker.mesh = jump_mesh
	marker.material_override = jump_mat
	marker_container.add_child(marker)
	marker.global_position = pos + Vector3(0, 0.1, 0)

func _get_ground_position(screen_pos: Vector2) -> Vector3:
	var camera = get_viewport().get_camera_3d()
	if not camera: return Vector3.INF
	var from = camera.project_ray_origin(screen_pos)
	var to = from + camera.project_ray_normal(screen_pos) * 1000.0
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(from, to) 
	var result = space_state.intersect_ray(query)
	if result: return result.position
	return Vector3.INF

# ==========================================
# HELPER: The "Grace" Stamina Drain
# ==========================================
func _grace_consume(amount: float) -> bool:
	if StaminaManager.has(amount):
		return StaminaManager.consume(amount)
	elif StaminaManager.stamina > 0.0:
		return StaminaManager.consume(StaminaManager.stamina)
	return false
