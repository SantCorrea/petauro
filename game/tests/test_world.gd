extends SceneTree

const SAVE_PATH: String = "user://petauro_milestone2_test.json"

var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var seed: int = 24681357
	var a: Dictionary = RegionGenerator.generate_region(seed, Vector2i(0, 0), 32, 16)
	var again: Dictionary = RegionGenerator.generate_region(seed, Vector2i(0, 0), 32, 16)
	_check(a["heights"] == again["heights"], "same seed: heights")
	_check(a["normals"] == again["normals"], "same seed: normals")
	_check(a["trees"] == again["trees"], "same seed: trees")
	_check(a["resources"] == again["resources"], "same seed: resources")

	var right: Dictionary = RegionGenerator.generate_region(seed, Vector2i(1, 0), 32, 16)
	var left: Dictionary = RegionGenerator.generate_region(seed, Vector2i(-1, 0), 32, 16)
	var heights_a: PackedFloat32Array = a["heights"]
	var heights_right: PackedFloat32Array = right["heights"]
	var heights_left: PackedFloat32Array = left["heights"]
	for z in range(17):
		_check(is_equal_approx(heights_a[z * 17 + 16], heights_right[z * 17]), "positive X border %d" % z)
		_check(is_equal_approx(heights_left[z * 17 + 16], heights_a[z * 17]), "negative X border %d" % z)
	var upper: Dictionary = RegionGenerator.generate_region(seed, Vector2i(0, -1), 32, 16)
	var heights_upper: PackedFloat32Array = upper["heights"]
	for x in range(17):
		_check(is_equal_approx(heights_upper[16 * 17 + x], heights_a[x]), "Z border %d" % x)

	var resources: Array = a["resources"]
	_check(not resources.is_empty(), "test region contains resources")
	if resources.is_empty():
		quit(failures)
		return
	var first: Dictionary = resources[0]
	var resource_id: String = String(first["id"])
	var kind: String = String(first["kind"])
	var inventory: Inventory = Inventory.new()
	var state: WorldState = WorldState.new()
	state.seed = seed
	_check(state.try_collect(resource_id, kind, inventory), "first collection succeeds")
	_check(not state.try_collect(resource_id, kind, inventory), "duplicate collection fails")
	_check(inventory.get_count(kind) == 1, "inventory counts only once")
	_check(SaveGame.save(state, inventory, SAVE_PATH, Vector3(12.0, 2.0, 14.0)), "save succeeds")
	var saved: Dictionary = SaveGame.load(SAVE_PATH)
	_check(not saved.is_empty(), "load succeeds")
	_check(saved.get("player_position", []) == [12.0, 2.0, 14.0], "player position persists")
	var loaded_state: WorldState = WorldState.new()
	var loaded_inventory: Inventory = Inventory.new()
	loaded_state.load_data(saved)
	loaded_inventory.load_data(saved["inventory"])
	_check(loaded_state.collected_ids.has(resource_id), "collection persists")
	_check(loaded_inventory.get_count(kind) == 1, "inventory persists")
	_check(not loaded_state.try_collect(resource_id, kind, loaded_inventory), "reloaded collection cannot duplicate")

	var streamer: WorldStreamer = WorldStreamer.new()
	root.add_child(streamer)
	var view: RegionView = RegionView.new()
	streamer.add_child(view)
	view.build(a, loaded_state.collected_ids)
	var terrain_mesh: ArrayMesh = (view.get_child(0) as MeshInstance3D).mesh
	var terrain_arrays: Array = terrain_mesh.surface_get_arrays(0)
	var terrain_vertices: PackedVector3Array = terrain_arrays[Mesh.ARRAY_VERTEX]
	var terrain_indices: PackedInt32Array = terrain_arrays[Mesh.ARRAY_INDEX]
	var edge_a: Vector3 = terrain_vertices[terrain_indices[1]] - terrain_vertices[terrain_indices[0]]
	var edge_b: Vector3 = terrain_vertices[terrain_indices[2]] - terrain_vertices[terrain_indices[0]]
	_check(edge_a.cross(edge_b).y < 0.0, "terrain triangles face upward with Godot clockwise winding")
	_check(not view.pickups.has(resource_id), "collected pickup absent after revisit")
	loaded_state.collected_ids.erase(resource_id)
	view.sync_pickups(loaded_state.collected_ids)
	_check(view.pickups.has(resource_id), "loading older state restores pickup without rebuilding ground")
	loaded_state.collected_ids[resource_id] = true
	view.sync_pickups(loaded_state.collected_ids)
	_check(not view.pickups.has(resource_id), "loading collected state removes pickup without rebuilding ground")
	streamer.active_regions[Vector2i.ZERO] = view
	_check(not view.pickups.is_empty(), "region has another pickup for interaction")
	if not view.pickups.is_empty():
		var next_id: String = String(view.pickups.keys()[0])
		var next_pickup: ResourcePickup = view.pickups[next_id]
		var before: int = loaded_inventory.get_count(next_pickup.kind)
		var actor: Node3D = Node3D.new()
		root.add_child(actor)
		actor.global_position = next_pickup.global_position - Vector3.UP
		var interaction: InteractionController = InteractionController.new()
		root.add_child(interaction)
		interaction.configure(actor, streamer, loaded_state, loaded_inventory)
		var collect_event: InputEventKey = InputEventKey.new()
		collect_event.physical_keycode = KEY_E
		collect_event.pressed = true
		interaction._unhandled_input(collect_event)
		_check(loaded_inventory.get_count(next_pickup.kind) == before + 1, "interaction collects only once")
		_check(not view.pickups.has(next_id), "interaction removes pickup from region")
		_check(not loaded_state.try_collect(next_id, next_pickup.kind, loaded_inventory), "interaction pickup cannot be duplicated")
		interaction.queue_free()
		actor.queue_free()
	var reference: WeakRef = weakref(view)
	view = null
	streamer.reset_regions()
	_check(streamer.active_count() == 0, "region removed from active set")
	await process_frame
	_check(reference.get_ref() == null, "unloaded region memory can be reclaimed")
	streamer.queue_free()
	await process_frame

	var moving_player: Node3D = Node3D.new()
	root.add_child(moving_player)
	var live_streamer: WorldStreamer = WorldStreamer.new()
	root.add_child(live_streamer)
	live_streamer.configure(moving_player, loaded_state)
	var loaded_origin: bool = false
	for frame in range(300):
		await process_frame
		if live_streamer.active_regions.has(Vector2i.ZERO):
			loaded_origin = true
			break
	_check(loaded_origin, "streamer loads player's region")
	if loaded_origin:
		var origin_view: RegionView = live_streamer.active_regions[Vector2i.ZERO]
		_check(not origin_view.pickups.has(resource_id), "streamed revisit omits collected resource")
		var origin_reference: WeakRef = weakref(origin_view)
		origin_view = null
		moving_player.position.x = 160.0
		await process_frame
		await process_frame
		_check(not live_streamer.active_regions.has(Vector2i.ZERO), "distant region unloaded")
		_check(origin_reference.get_ref() == null, "streamed region memory can be reclaimed")
	live_streamer.queue_free()
	moving_player.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("World tests: %d failure(s)" % failures)
	quit(0 if failures == 0 else 1)


func _check(condition: bool, description: String) -> void:
	if condition:
		return
	failures += 1
	push_error("FAIL: %s" % description)
