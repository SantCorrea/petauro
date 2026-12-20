extends SceneTree

const SEED: int = 24681357
const REGION_SIZE: int = 32
const CELLS: int = 16
const SAMPLES: int = 40


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	RegionGenerator.generate_region(SEED, Vector2i.ZERO, REGION_SIZE, CELLS)
	var times_ms: Array[float] = []
	var vertices: int = 0
	var trees: int = 0
	var resources: int = 0
	for i in range(SAMPLES):
		var coord: Vector2i = Vector2i(i % 8 - 4, floori(float(i) / 8.0) - 2)
		var started: int = Time.get_ticks_usec()
		var data: Dictionary = RegionGenerator.generate_region(SEED, coord, REGION_SIZE, CELLS)
		times_ms.append(float(Time.get_ticks_usec() - started) / 1000.0)
		vertices += (CELLS + 1) * (CELLS + 1)
		trees += (data["trees"] as Array).size()
		resources += (data["resources"] as Array).size()
	times_ms.sort()
	var total: float = 0.0
	for elapsed in times_ms:
		total += elapsed
	print("Generation benchmark: %d regions, %d vertices, %d trees, %d resources" % [SAMPLES, vertices, trees, resources])
	print("Data generation: median %.3f ms, p95 %.3f ms, mean %.3f ms, max %.3f ms" % [
		times_ms[SAMPLES >> 1], times_ms[ceili(float(SAMPLES) * 0.95) - 1], total / float(SAMPLES), times_ms[-1]
	])
	var build_times_ms: Array[float] = []
	for i in range(10):
		var data: Dictionary = RegionGenerator.generate_region(SEED, Vector2i(i, 2), REGION_SIZE, CELLS)
		var view: RegionView = RegionView.new()
		root.add_child(view)
		var started: int = Time.get_ticks_usec()
		view.build(data, {})
		build_times_ms.append(float(Time.get_ticks_usec() - started) / 1000.0)
		view.queue_free()
	await process_frame
	build_times_ms.sort()
	print("Region view build: median %.3f ms, p95 %.3f ms, max %.3f ms (10 regions)" % [
		build_times_ms[5], build_times_ms[9], build_times_ms[-1]
	])
	quit()
