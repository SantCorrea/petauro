extends SceneTree

const SAVE_PATH: String = "user://petauro_controls_test.json"

var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Node3D = scene.instantiate()
	main.set("save_path", SAVE_PATH)
	root.add_child(main)
	var player: CharacterBody3D = main.get_node("Player")
	var streamer: WorldStreamer = main.get_node("WorldStreamer")
	for frame in range(240):
		await process_frame
	_check(player.is_on_floor(), "player lands on terrain")

	var yaw: Node3D = player.get_node("CameraYaw")
	var pitch: Node3D = player.get_node("CameraYaw/CameraPitch")
	var old_yaw: float = yaw.rotation.y
	var old_pitch: float = pitch.rotation.x
	player.call("_apply_mouse_look", Vector2(60.0, -20.0))
	_check(not is_equal_approx(yaw.rotation.y, old_yaw), "mouse changes camera yaw")
	_check(not is_equal_approx(pitch.rotation.x, old_pitch), "mouse changes camera pitch")
	var camera: Camera3D = player.get_node("CameraYaw/CameraPitch/SpringArm3D/Camera3D")
	_check(camera.global_position.distance_to(player.global_position) > 1.5, "camera follows at third-person distance")

	var inventory: Inventory = main.get("inventory")
	inventory.add("seeds", 2)
	var saved_position: Vector3 = player.global_position
	var save_event: InputEventKey = InputEventKey.new()
	save_event.keycode = KEY_F6
	save_event.pressed = true
	Input.parse_input_event(save_event)
	await process_frame
	_check(FileAccess.file_exists(SAVE_PATH), "F6 writes save")
	var restored_id: String = ""
	var restored_view: RegionView = null
	for region in streamer.active_regions.values():
		var view: RegionView = region
		if not view.pickups.is_empty():
			restored_view = view
			var pickup: ResourcePickup = view.pickups.values()[0]
			restored_id = pickup.resource_id
			var state: WorldState = main.get("state")
			_check(state.try_collect(pickup.resource_id, pickup.kind, inventory), "pickup after save succeeds")
			streamer.remove_resource(pickup.resource_id)
			break
	_check(not restored_id.is_empty(), "active world has a pickup to restore")
	inventory.add("seeds", 3)
	player.global_position += Vector3(1.0, 0.0, 0.0)
	var regions_before: int = streamer.active_count()
	var load_event: InputEventKey = InputEventKey.new()
	load_event.keycode = KEY_F9
	load_event.pressed = true
	Input.parse_input_event(load_event)
	await process_frame
	_check(player.global_position.distance_to(saved_position) < 0.1, "one F9 restores position")
	_check(inventory.get_count("seeds") == 2, "one F9 restores inventory")
	_check(streamer.active_count() == regions_before, "F9 keeps active terrain")
	_check(String(main.get("message")) == "Partida cargada", "F9 reports load")
	if restored_view != null:
		_check(restored_view.pickups.has(restored_id), "one F9 restores an active pickup")

	var jump_event: InputEventKey = InputEventKey.new()
	jump_event.physical_keycode = KEY_SPACE
	jump_event.pressed = true
	Input.parse_input_event(jump_event)
	await physics_frame
	await physics_frame
	jump_event.pressed = false
	Input.parse_input_event(jump_event)
	_check(player.velocity.y > 0.0, "Space action starts a jump")
	main.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("Player controls tests: %d failure(s)" % failures)
	quit(0 if failures == 0 else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		return
	failures += 1
	push_error("FAIL: %s" % description)
