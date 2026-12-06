extends CharacterBody3D
class_name RoamingGhost

@export var roam_radius := 13.0
@export var move_speed := 1.8
@export var hunt_speed := 3.0
@export var detection_range := 7.0

var home_position := Vector3.ZERO
var target_position := Vector3.ZERO
var change_timer := 0.0

func _ready() -> void:
	home_position = global_position
	_pick_target()

func _physics_process(delta: float) -> void:
	change_timer -= delta
	var closest: Node3D
	var closest_distance := detection_range
	for candidate in get_tree().get_nodes_in_group("players"):
		if not is_instance_valid(candidate):
			continue
		var distance := global_position.distance_to(candidate.global_position)
		if distance < closest_distance:
			closest_distance = distance
			closest = candidate
	var hunting := closest != null
	if hunting:
		target_position = closest.global_position
	elif change_timer <= 0.0 or global_position.distance_to(target_position) < 1.0:
		_pick_target()
	var direction := Vector3(target_position.x - global_position.x, 0, target_position.z - global_position.z).normalized()
	var speed := hunt_speed if hunting else move_speed
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	velocity.y = 0.0
	if direction.length() > 0.05:
		look_at(global_position + direction, Vector3.UP)
	move_and_slide()

func _pick_target() -> void:
	target_position = home_position + Vector3(randf_range(-roam_radius, roam_radius), 0, randf_range(-roam_radius, roam_radius))
	change_timer = randf_range(3.0, 7.0)
