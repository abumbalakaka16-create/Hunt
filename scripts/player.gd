extends CharacterBody3D
class_name HuntPlayer

@export var walk_speed := 4.2
@export var sprint_speed := 6.5
@export var mouse_sensitivity := 0.002
@export var touch_sensitivity := 0.004
@export var gravity := 18.0

var pitch := 0.0
var camera: Camera3D
var look_finger := -1

func _ready() -> void:
	var body_shape := CapsuleShape3D.new()
	body_shape.radius = 0.35
	body_shape.height = 1.7
	var collision := CollisionShape3D.new()
	collision.shape = body_shape
	collision.position.y = 0.85
	add_child(collision)
	var head := Node3D.new()
	head.position.y = 1.55
	add_child(head)
	camera = Camera3D.new()
	camera.fov = 78.0
	head.add_child(camera)
	if is_multiplayer_authority():
		camera.current = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_look(event.relative, mouse_sensitivity)
	elif event is InputEventScreenTouch:
		if event.pressed and event.position.x > get_viewport().get_visible_rect().size.x * 0.42:
			look_finger = event.index
		elif not event.pressed and event.index == look_finger:
			look_finger = -1
	elif event is InputEventScreenDrag and event.index == look_finger:
		_rotate_look(event.relative, touch_sensitivity)
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _rotate_look(relative: Vector2, sensitivity: float) -> void:
	rotate_y(-relative.x * sensitivity)
	pitch = clampf(pitch - relative.y * sensitivity, -1.45, 1.45)
	camera.rotation.x = pitch

func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		return
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	move_and_slide()

func get_view_camera() -> Camera3D:
	return camera
