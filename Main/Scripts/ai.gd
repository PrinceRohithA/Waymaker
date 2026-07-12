extends CharacterBody3D
class_name AI

@onready var spring := $SpringArm3D

# --- ANIMATION VARIABLES ---
@onready var anim_tree := $AnimationTree
@onready var anim_playback = anim_tree.get("parameters/playback")
var was_in_air: bool = false

# --- MOVEMENT VARIABLES ---
@export var ground_speed := 5.0 
@export var air_speed := 1.5    
@export var jump_force := 8.0 

@export var normal_rotation: Vector3
@export var planning_rotation: Vector3
@export var normal_length := 5.0
@export var planning_length := 15.0

var gravity := 9.8
var spring_offset: Vector3

# --- MECHANIC TRACKERS ---
var stuck_time: float = 0.0 
var has_queued_jump: bool = false

# --- TUNING ---
@export var look_ahead_distance: float = 2.5
@export var jump_trigger_radius: float = 0.8  
@export var line_engage_distance: float = 6.0 

func _ready() -> void:
	spring_offset = spring.position
	spring.top_level = true 
	
	Global.player_entered_timeslow_area.connect(enter_planning)
	Global.player_exited_timeslow_area.connect(exit_planning)

# --- MATH: Vector Projection onto a Line Segment ---
func _closest_point_on_segment(p: Vector2, a: Vector2, b: Vector2) -> Vector2:
	var ap = p - a
	var ab = b - a
	var ab2 = ab.length_squared()
	if ab2 == 0.0: return a
	var t = clamp(ap.dot(ab) / ab2, 0.0, 1.0)
	return a + ab * t

func _physics_process(delta):
	if spring: spring.global_position = self.global_position + spring_offset

	# GRAVITY
	if !is_on_floor():
		velocity.y -= gravity * delta * TimeManager.world_scale
	else:
		if velocity.y < 0: velocity.y = 0

	var active_speed = ground_speed if is_on_floor() else air_speed
	var flat_pos = Vector2(global_position.x, global_position.z)

	# ---------------------------------------------------------
	# 1. JUMP TRIGGER (With Buffer/Queueing)
	# ---------------------------------------------------------
	for i in range(GameManager.jumps.size() - 1, -1, -1):
		var jp = GameManager.jumps[i]
		if flat_pos.distance_to(Vector2(jp.x, jp.z)) <= jump_trigger_radius:
			# We hit a circle! Delete it and queue the jump up.
			has_queued_jump = true
			GameManager.jumps.remove_at(i)
			GameManager.notify_update()

	if has_queued_jump and is_on_floor():
		velocity.y = jump_force * sqrt(TimeManager.world_scale)
		has_queued_jump = false
	
	# ---------------------------------------------------------
	# 2. SEGMENT DISCOVERY & PROJECTION
	# ---------------------------------------------------------
	var best_stroke_idx = -1
	var best_seg_idx = -1
	var min_dist = INF
	var closest_proj = Vector2.ZERO

	for s_idx in range(GameManager.strokes.size()):
		var stroke = GameManager.strokes[s_idx]
		var pts = stroke.points
		
		for i in range(stroke.progress, pts.size() - 1):
			var a = Vector2(pts[i].x, pts[i].z)
			var b = Vector2(pts[i+1].x, pts[i+1].z)
			
			var proj = _closest_point_on_segment(flat_pos, a, b)
			var d = flat_pos.distance_to(proj)
			
			if d < min_dist:
				min_dist = d
				best_stroke_idx = s_idx
				best_seg_idx = i
				closest_proj = proj

	# ---------------------------------------------------------
	# 3. STEERING OR FALLBACK
	# ---------------------------------------------------------
	if best_stroke_idx != -1 and min_dist < line_engage_distance:
		var stroke = GameManager.strokes[best_stroke_idx]
		var pts = stroke.points
		
		if stroke.progress != best_seg_idx:
			stroke.progress = best_seg_idx
			GameManager.notify_update()
			
		var last_p = Vector2(pts[-1].x, pts[-1].z)
		if flat_pos.distance_to(last_p) < 1.0:
			GameManager.strokes.remove_at(best_stroke_idx)
			GameManager.notify_update()
			
		else:
			var target_p = pts[-1] 
			var dist_needed = look_ahead_distance
			var current_p = closest_proj
			
			for i in range(best_seg_idx, pts.size() - 1):
				var next_node = Vector2(pts[i+1].x, pts[i+1].z)
				var d_to_next = current_p.distance_to(next_node)
				
				if dist_needed <= d_to_next:
					var dir = (next_node - current_p).normalized()
					var final_target2D = current_p + dir * dist_needed
					target_p = Vector3(final_target2D.x, 0, final_target2D.y) 
					break
				else:
					dist_needed -= d_to_next
					current_p = next_node

			var flat_target = Vector3(target_p.x, global_position.y, target_p.z)
			var direction = global_position.direction_to(flat_target).normalized()

			velocity.x = direction.x * active_speed * TimeManager.world_scale
			velocity.z = direction.z * active_speed * TimeManager.world_scale

			if direction.length() > 0.1:
				var look_pos = global_position - direction
				look_at(Vector3(look_pos.x, global_position.y, look_pos.z), Vector3.UP)
				
	else:
		velocity.x = 0
		velocity.z = active_speed * TimeManager.world_scale
		rotation.y = lerp_angle(rotation.y, 0.0, 10.0 * delta)

	# ---------------------------------------------------------
	# 4. ANIMATION STATE MACHINE
	# ---------------------------------------------------------
	if is_on_floor():
		if was_in_air:
			# We just hit the ground this frame!
			was_in_air = false
		else:
			# We are safely on the ground and running
			anim_playback.travel("run_run")
	else:
		was_in_air = true
		if velocity.y > 0:
			# Moving upwards
			anim_playback.travel("jump_jump")
		else:
			# Falling downwards
			anim_playback.travel("floating_floating")

	# Move the character based on all the math above
	move_and_slide()
	
	# ---------------------------------------------------------
	# 5. DEATH CHECK: DELAYED LOST MOMENTUM 
	# ---------------------------------------------------------
	var actual_speed = velocity.length()
		
	if actual_speed < 0.5:
		# Player is stuck, start counting up!
		stuck_time += delta
		
		# If they've been stuck for 2 straight seconds, trigger death
		if stuck_time >= 0.5:
			Global.player_died.emit()
			stuck_time = 0.0 # Reset to avoid spamming the signal
	else:
		# Player regained speed! Instantly forgive them and reset the timer
		stuck_time = 0.0


# -------------------------------------------------------------
# CAMERA TWEENS (Basis Slerp Fix)
# -------------------------------------------------------------
func enter_planning():
	var tween = create_tween()
	tween.set_parallel(true)
	
	var start_basis = spring.transform.basis
	var end_basis = Basis.from_euler(planning_rotation * (PI / 180.0))
	
	tween.tween_method(
		func(t: float): spring.transform.basis = start_basis.slerp(end_basis, t),
		0.0,
		1.0,
		0.4
	)
	
	tween.tween_property(spring, "spring_length", planning_length, 0.4)
	
	var tween2 = create_tween()
	tween2.set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	tween2.tween_property(Engine, "time_scale", 0.15, 0.75)

func exit_planning():
	var tween = create_tween()
	tween.set_parallel(true)
	
	var start_basis = spring.transform.basis
	var end_basis = Basis.from_euler(normal_rotation * (PI / 180.0))
	
	tween.tween_method(
		func(t: float): spring.transform.basis = start_basis.slerp(end_basis, t),
		0.0,
		1.0,
		0.4
	)
	
	tween.tween_property(spring, "spring_length", normal_length, 0.4)
	
	var tween2 = create_tween()
	tween2.set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	tween2.tween_property(Engine, "time_scale", 1.0, 0.75)
