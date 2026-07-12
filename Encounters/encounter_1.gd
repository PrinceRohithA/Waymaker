extends Node3D

var objects: Array[PackedScene] = [
	preload("res://Props/Cars/ambulance.tscn"),
	preload("res://Props/Cars/coupe_005.tscn"),
	preload("res://Props/Cars/pick_up_006.tscn"),
	preload("res://Props/Cars/police_car.tscn"),
	preload("res://Props/Cars/sedan_blue.tscn"),
	preload("res://Props/Cars/sport_car_006.tscn"),
	preload("res://Props/Cars/station_wagon_004.tscn"),
	preload("res://Props/Cars/truck_003.tscn"),
	preload("res://Props/Cars/van_006.tscn")
]

var left_side_prop_pos_min: Vector3 = Vector3(1, 3, -1.25)
var left_side_prop_pos_max: Vector3 = Vector3(4.5, 3, 1.25)

var right_side_prop_pos_min: Vector3 = Vector3(-4.5, 3, -1.25)
var right_side_prop_pos_max: Vector3 = Vector3(-1, 3, 1.25)


func _ready() -> void:
	var prop = objects.pick_random().instantiate()
	_spawn_prop(prop, left_side_prop_pos_min, left_side_prop_pos_max)
	prop = objects.pick_random().instantiate()
	_spawn_prop(prop, right_side_prop_pos_min, right_side_prop_pos_max)


func _spawn_prop(prop: Prop, pos_min: Vector3, pos_max: Vector3) -> void:
	prop.position = Vector3(
		randf_range(pos_min.x, pos_max.x),
		3.0, 
		randf_range(pos_min.z, pos_max.z)
	)
	prop.rotation_degrees = Vector3(randi_range(0, 360), randi_range(0, 360), randi_range(0, 360))
	add_child(prop)
