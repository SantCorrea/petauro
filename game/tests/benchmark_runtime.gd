extends SceneTree

const FRAMES: int = 240


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	if main_scene == null:
		push_error("Could not load main scene")
		quit(1)
		return
	var main: Node3D = main_scene.instantiate()
	root.add_child(main)
	var streamer: WorldStreamer = main.get_node("WorldStreamer")
	var player: CharacterBody3D = main.get_node("Player")
	var total_frame_ms: float = 0.0
	var max_frame_ms: float = 0.0
	for frame in range(FRAMES):
		await process_frame
		var frame_ms: float = float(Performance.get_monitor(Performance.TIME_PROCESS)) * 1000.0
		total_frame_ms += frame_ms
		max_frame_ms = maxf(max_frame_ms, frame_ms)
	print("Runtime headless: %d frames, %d active regions, %d generated, last data %.3f ms, last build %.3f ms" % [
		FRAMES, streamer.active_count(), streamer.generated_count, streamer.last_generation_ms, streamer.last_build_ms
	])
	print("Headless process time: mean %.3f ms, max %.3f ms (excludes GPU rendering)" % [
		total_frame_ms / float(FRAMES), max_frame_ms
	])
	var expected_height: float = RegionGenerator.height_at(streamer.world_seed, player.global_position.x, player.global_position.z)
	print("Player ground check: y %.3f, expected terrain %.3f, on_floor %s" % [
		player.global_position.y, expected_height, player.is_on_floor()
	])
	if not player.is_on_floor() or player.global_position.y < expected_height - 0.5:
		push_error("Player fell through terrain")
		quit(1)
		return
	var expected: int = (streamer.load_radius * 2 + 1) * (streamer.load_radius * 2 + 1)
	if streamer.active_count() != expected:
		push_error("Expected %d active regions, got %d" % [expected, streamer.active_count()])
		quit(1)
		return
	main.queue_free()
	await process_frame
	quit()
