extends Node3D
class_name WorldStreamer

@export var world_seed: int = 12345
@export_range(16, 128, 8) var region_size: int = 32
@export_range(8, 64, 1) var grid_cells: int = 16
@export_range(1, 4, 1) var load_radius: int = 1

var player: Node3D
var state: WorldState
var active_regions: Dictionary = {}
var generated_count: int = 0
var last_generation_ms: float = 0.0
var last_build_ms: float = 0.0

var _center: Vector2i = Vector2i(2147483647, 2147483647)
var _worker: Thread
var _worker_coord: Vector2i
var _worker_epoch: int = 0
var _epoch: int = 0
var _worker_started_us: int = 0


func configure(target: Node3D, world_state: WorldState) -> void:
	player = target
	state = world_state
	world_seed = state.seed


func _process(_delta: float) -> void:
	if player == null or state == null:
		return
	var new_center: Vector2i = Vector2i(floori(player.global_position.x / float(region_size)), floori(player.global_position.z / float(region_size)))
	if new_center != _center:
		_center = new_center
		_unload_distant_regions()
	_poll_worker()
	if _worker == null:
		_start_next_region()


func reset_regions() -> void:
	_epoch += 1
	for region in active_regions.values():
		(region as RegionView).queue_free()
	active_regions.clear()
	_center = Vector2i(2147483647, 2147483647)
	if state != null:
		world_seed = state.seed


func active_count() -> int:
	return active_regions.size()


func get_nearest_resource(world_position: Vector3, reach: float) -> ResourcePickup:
	var nearest: ResourcePickup = null
	var nearest_distance: float = reach * reach
	for region in active_regions.values():
		var view: RegionView = region
		for pickup_node in view.pickups.values():
			var pickup: ResourcePickup = pickup_node
			var distance: float = world_position.distance_squared_to(pickup.global_position)
			if distance < nearest_distance:
				nearest = pickup
				nearest_distance = distance
	return nearest


func remove_resource(resource_id: String) -> void:
	for region in active_regions.values():
		var view: RegionView = region
		if view.pickups.has(resource_id):
			view.remove_pickup(resource_id)
			return


func refresh_collected_resources() -> void:
	for region in active_regions.values():
		var view: RegionView = region
		view.sync_pickups(state.collected_ids)


func _unload_distant_regions() -> void:
	for coord in active_regions.keys():
		var key: Vector2i = coord
		if not _is_wanted(key):
			var region: RegionView = active_regions[key]
			active_regions.erase(key)
			region.queue_free()


func _is_wanted(coord: Vector2i) -> bool:
	return absi(coord.x - _center.x) <= load_radius and absi(coord.y - _center.y) <= load_radius


func _start_next_region() -> void:
	var found: bool = false
	var best: Vector2i = _center
	var best_distance: int = 2147483647
	for z in range(-load_radius, load_radius + 1):
		for x in range(-load_radius, load_radius + 1):
			var coord: Vector2i = _center + Vector2i(x, z)
			if active_regions.has(coord):
				continue
			var distance: int = x * x + z * z
			if not found or distance < best_distance:
				found = true
				best = coord
				best_distance = distance
	if not found:
		return
	_worker = Thread.new()
	_worker_coord = best
	_worker_epoch = _epoch
	_worker_started_us = Time.get_ticks_usec()
	var error: Error = _worker.start(Callable(self, "_generate_data").bind(world_seed, best, region_size, grid_cells))
	if error != OK:
		push_error("Could not start region worker: %s" % error)
		_worker = null


func _generate_data(seed: int, coord: Vector2i, size: int, cells: int) -> Dictionary:
	return RegionGenerator.generate_region(seed, coord, size, cells)


func _poll_worker() -> void:
	if _worker == null or _worker.is_alive():
		return
	var data: Dictionary = _worker.wait_to_finish()
	_worker = null
	last_generation_ms = float(Time.get_ticks_usec() - _worker_started_us) / 1000.0
	if _worker_epoch != _epoch or not _is_wanted(_worker_coord) or active_regions.has(_worker_coord):
		return
	var build_start: int = Time.get_ticks_usec()
	var view: RegionView = RegionView.new()
	view.name = "Region_%d_%d" % [_worker_coord.x, _worker_coord.y]
	view.position = Vector3(float(_worker_coord.x * region_size), 0.0, float(_worker_coord.y * region_size))
	add_child(view)
	view.build(data, state.collected_ids)
	active_regions[_worker_coord] = view
	last_build_ms = float(Time.get_ticks_usec() - build_start) / 1000.0
	generated_count += 1


func _exit_tree() -> void:
	if _worker != null:
		_worker.wait_to_finish()
		_worker = null
