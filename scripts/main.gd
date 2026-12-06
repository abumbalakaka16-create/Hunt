extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const GHOST_SCRIPT = preload("res://scripts/ghost.gd")
const MAX_PLAYERS := 6
const PORT := 2456

var player: HuntPlayer
var ghost: RoamingGhost
var network_peer: ENetMultiplayerPeer
var status_label: Label
var evidence_label: Label
var evidence_count := 0
var mobile_controls := false

func _ready() -> void:
	_build_world()
	_build_ui()
	_spawn_player()
	_spawn_ghost()
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	status_label.text = "Search for anomalies. Use touch controls or keyboard. Host / Join to play online."

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("host_game"):
		host_game()
	if Input.is_action_just_pressed("join_game"):
		join_game("127.0.0.1")
	if Input.is_action_just_pressed("interact"):
		_investigate()

func _build_world() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.008, 0.01, 0.018)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.22, 0.25, 0.34)
	env.ambient_light_energy = 0.25
	world.environment = env
	add_child(world)
	_add_box("Floor", Vector3(0,-0.2,0), Vector3(24,0.4,24), Color(0.09,0.10,0.12))
	_add_box("NorthWall", Vector3(0,2,-12), Vector3(24,4,0.35), Color(0.12,0.13,0.16))
	_add_box("SouthWall", Vector3(0,2,12), Vector3(24,4,0.35), Color(0.12,0.13,0.16))
	_add_box("EastWall", Vector3(12,2,0), Vector3(0.35,4,24), Color(0.12,0.13,0.16))
	_add_box("WestWall", Vector3(-12,2,0), Vector3(0.35,4,24), Color(0.12,0.13,0.16))
	_add_box("DividerA", Vector3(-4,1.5,1), Vector3(0.25,3,9), Color(0.07,0.08,0.1))
	_add_box("DividerB", Vector3(4,1.5,-3), Vector3(0.25,3,9), Color(0.07,0.08,0.1))
	_add_light(Vector3(0,3.2,0), Color(0.55,0.65,1.0), 1.2, 15)
	_add_light(Vector3(-7,2.8,-7), Color(0.45,0.58,1.0), 0.7, 8)

func _add_light(pos: Vector3, tint: Color, energy: float, radius: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = radius
	add_child(light)

func _add_box(label: String, pos: Vector3, dimensions: Vector3, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dimensions
	mesh.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.95
	mesh.material_override = material
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := ColorRect.new()
	panel.color = Color(0.01,0.015,0.025,0.72)
	panel.position = Vector2(16,16)
	panel.size = Vector2(600,100)
	layer.add_child(panel)
	status_label = Label.new()
	status_label.position = Vector2(28,24)
	status_label.size = Vector2(570,54)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_font_size_override("font_size",16)
	layer.add_child(status_label)
	evidence_label = Label.new()
	evidence_label.position = Vector2(28,76)
	evidence_label.text = "Evidence: 0 / 3"
	evidence_label.add_theme_font_size_override("font_size",15)
	layer.add_child(evidence_label)
	var crosshair := Label.new()
	crosshair.text = "+"
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-8,-16)
	crosshair.add_theme_font_size_override("font_size",24)
	layer.add_child(crosshair)
	_build_mobile_controls(layer)

func _build_mobile_controls(layer: CanvasLayer) -> void:
	mobile_controls = true
	_add_touch_button(layer, "◀", "move_left", Vector2(24, -112), false)
	_add_touch_button(layer, "▶", "move_right", Vector2(190, -112), false)
	_add_touch_button(layer, "▲", "move_forward", Vector2(107, -196), false)
	_add_touch_button(layer, "▼", "move_back", Vector2(107, -28), false)
	_add_touch_button(layer, "RUN", "sprint", Vector2(-188, -190), true)
	_add_touch_button(layer, "INVESTIGATE", "interact", Vector2(-210, -94), true)
	_add_ui_action_button(layer, "HOST", Vector2(-188, -292), Callable(self, "host_game"))
	_add_ui_action_button(layer, "JOIN", Vector2(-94, -292), Callable(self, "_join_default"))

func _add_touch_button(layer: CanvasLayer, caption: String, action: String, offset: Vector2, right_side: bool) -> void:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(76, 76) if caption.length() <= 2 else Vector2(112, 62)
	button.add_theme_font_size_override("font_size", 15)
	button.modulate = Color(1, 1, 1, 0.78)
	if right_side:
		button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	else:
		button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	button.position = offset
	layer.add_child(button)
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))
	button.tree_exiting.connect(func(): Input.action_release(action))

func _add_ui_action_button(layer: CanvasLayer, caption: String, offset: Vector2, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(84, 46)
	button.add_theme_font_size_override("font_size", 14)
	button.modulate = Color(1, 1, 1, 0.82)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	button.position = offset
	layer.add_child(button)
	button.pressed.connect(callback)

func _join_default() -> void:
	join_game("127.0.0.1")

func _spawn_player() -> void:
	player = PLAYER_SCRIPT.new()
	player.name = "Player_%d" % multiplayer.get_unique_id()
	player.position = Vector3(0,0.1,7)
	player.add_to_group("players")
	add_child(player)

func _spawn_ghost() -> void:
	ghost = GHOST_SCRIPT.new()
	ghost.name = "RoamingGhost"
	ghost.position = Vector3(0,0.1,-5)
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.48
	sphere.height = 1.8
	mesh.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42,0.82,1.0,0.45)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.12,0.45,0.8)
	mesh.material_override = mat
	ghost.add_child(mesh)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45
	capsule.height = 1.8
	collision.shape = capsule
	ghost.add_child(collision)
	add_child(ghost)

func _investigate() -> void:
	if not is_instance_valid(player):
		return
	var cam := player.get_view_camera()
	var start := cam.global_position
	var finish := start + (-cam.global_transform.basis.z * 4.0)
	var query := PhysicsRayQueryParameters3D.create(start, finish)
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() and player.global_position.distance_to(Vector3(0,0,-5)) >= 4.0:
		status_label.text = "No reading. Search the darker rooms."
		return
	evidence_count = mini(evidence_count + 1, 3)
	evidence_label.text = "Evidence: %d / 3" % evidence_count
	status_label.text = "Paranormal reading recorded." if evidence_count < 3 else "Three readings collected. Haunting confirmed!"

func host_game() -> void:
	if multiplayer.multiplayer_peer != null:
		return
	network_peer = ENetMultiplayerPeer.new()
	var error := network_peer.create_server(PORT, MAX_PLAYERS - 1)
	if error != OK:
		status_label.text = "Host failed: %s" % error_string(error)
		return
	multiplayer.multiplayer_peer = network_peer
	status_label.text = "Hosting on UDP %d. Max party: %d." % [PORT, MAX_PLAYERS]

func join_game(address: String) -> void:
	if multiplayer.multiplayer_peer != null:
		return
	network_peer = ENetMultiplayerPeer.new()
	var error := network_peer.create_client(address, PORT)
	if error != OK:
		status_label.text = "Join failed: %s" % error_string(error)
		return
	multiplayer.multiplayer_peer = network_peer
	status_label.text = "Connecting to %s:%d..." % [address, PORT]

func _on_peer_connected(peer_id: int) -> void:
	status_label.text = "Investigator %d connected." % peer_id

func _on_peer_disconnected(peer_id: int) -> void:
	status_label.text = "Investigator %d disconnected." % peer_id
