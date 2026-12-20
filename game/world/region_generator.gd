extends RefCounted
class_name RegionGenerator

## Version 1 of the engine-independent region data contract.
const DATA_VERSION: int = 1
const TREE_CELL_SIZE: int = 8


static func generate_region(seed: int, coord: Vector2i, region_size: int, cells: int) -> Dictionary:
	var heights: PackedFloat32Array = PackedFloat32Array()
	var normals: PackedVector3Array = PackedVector3Array()
	heights.resize((cells + 1) * (cells + 1))
	normals.resize(heights.size())
	var origin_x: float = float(coord.x * region_size)
	var origin_z: float = float(coord.y * region_size)
	var step: float = float(region_size) / float(cells)
	for z: int in range(cells + 1):
		for x: int in range(cells + 1):
			var world_x: float = origin_x + x * step
			var world_z: float = origin_z + z * step
			var index: int = z * (cells + 1) + x
			heights[index] = height_at(seed, world_x, world_z)
			normals[index] = normal_at(seed, world_x, world_z)

	var trees: Array[Dictionary] = []
	var resources: Array[Dictionary] = []
	var tree_cells: int = region_size / TREE_CELL_SIZE
	for z: int in range(tree_cells):
		for x: int in range(tree_cells):
			var gx: int = coord.x * tree_cells + x
			var gz: int = coord.y * tree_cells + z
			var tree_roll: int = _hash(seed, gx, gz, 11)
			var has_resource_tree: bool = tree_roll % 100 < 72
			if has_resource_tree:
				var world_x: float = origin_x + float(x * TREE_CELL_SIZE + 4) + _unit(seed, gx, gz, 12) * 3.0
				var world_z: float = origin_z + float(z * TREE_CELL_SIZE + 4) + _unit(seed, gx, gz, 13) * 3.0
				# Keep resource placement and IDs stable for existing saves.
				if tree_roll % 100 < 56 and not _is_open_corridor(seed, world_x, world_z):
					var tree_height: float = height_at(seed, world_x, world_z)
					var tree_kind: int = _hash(seed, gx, gz, 14) % 2
					var tree_scale: float = 0.75 + (_unit(seed, gx, gz, 15) + 1.0) * 0.35
					trees.append({"x": world_x, "y": tree_height, "z": world_z, "kind": tree_kind, "scale": tree_scale})

				# Insects and seeds occur near trees; each grid cell owns stable IDs.
				if _hash(seed, gx, gz, 16) % 100 < 58:
					var kind: String = "insects" if _hash(seed, gx, gz, 17) % 2 == 0 else "seeds"
					var item_x: float = clampf(world_x + _unit(seed, gx, gz, 18) * 1.7, origin_x + 0.5, origin_x + region_size - 0.5)
					var item_z: float = clampf(world_z + _unit(seed, gx, gz, 19) * 1.7, origin_z + 0.5, origin_z + region_size - 0.5)
					resources.append(_resource_record(coord, z * tree_cells + x, kind, item_x, item_z, seed))
			else:
				# Natural materials favor open cells.
				if _hash(seed, gx, gz, 20) % 100 < 46:
					var item_x: float = origin_x + float(x * TREE_CELL_SIZE + 4) + _unit(seed, gx, gz, 21) * 2.0
					var item_z: float = origin_z + float(z * TREE_CELL_SIZE + 4) + _unit(seed, gx, gz, 22) * 2.0
					resources.append(_resource_record(coord, z * tree_cells + x, "materials", item_x, item_z, seed))

	return {
		"version": DATA_VERSION,
		"seed": seed,
		"coord": coord,
		"region_size": region_size,
		"cells": cells,
		"heights": heights,
		"normals": normals,
		"trees": trees,
		"resources": resources,
	}


static func height_at(seed: int, world_x: float, world_z: float) -> float:
	return _value_noise(seed, world_x, world_z, 48.0, 1) * 3.2 + _value_noise(seed, world_x, world_z, 16.0, 2) * 0.85


static func normal_at(seed: int, world_x: float, world_z: float) -> Vector3:
	var sample: float = 0.5
	return Vector3(
		height_at(seed, world_x - sample, world_z) - height_at(seed, world_x + sample, world_z),
		2.0 * sample,
		height_at(seed, world_x, world_z - sample) - height_at(seed, world_x, world_z + sample)
	).normalized()


static func _is_open_corridor(seed: int, world_x: float, world_z: float) -> bool:
	var center: float = roundf(world_x / 64.0) * 64.0 + sin(world_z * 0.035 + float(seed % 1000) * 0.01) * 5.0
	return absf(world_x - center) < 8.0


static func _resource_record(coord: Vector2i, cell_index: int, kind: String, world_x: float, world_z: float, seed: int) -> Dictionary:
	return {
		"id": "%d:%d:%d" % [coord.x, coord.y, cell_index],
		"kind": kind,
		"x": world_x,
		"y": height_at(seed, world_x, world_z),
		"z": world_z,
	}


static func _value_noise(seed: int, world_x: float, world_z: float, scale: float, salt: int) -> float:
	var gx: float = world_x / scale
	var gz: float = world_z / scale
	var ix: int = floori(gx)
	var iz: int = floori(gz)
	var tx: float = gx - float(ix)
	var tz: float = gz - float(iz)
	tx = tx * tx * (3.0 - 2.0 * tx)
	tz = tz * tz * (3.0 - 2.0 * tz)
	var a: float = lerpf(_unit(seed, ix, iz, salt), _unit(seed, ix + 1, iz, salt), tx)
	var b: float = lerpf(_unit(seed, ix, iz + 1, salt), _unit(seed, ix + 1, iz + 1, salt), tx)
	return lerpf(a, b, tz)


static func _unit(seed: int, x: int, z: int, salt: int) -> float:
	return float(_hash(seed, x, z, salt)) / 1073741823.5 - 1.0


static func _hash(seed: int, x: int, z: int, salt: int) -> int:
	var value: int = seed & 0x7fffffff
	value = ((value ^ ((x * 73856093) & 0x7fffffff)) * 1103515245 + 12345) & 0x7fffffff
	value = ((value ^ ((z * 19349663) & 0x7fffffff)) * 1103515245 + 12345) & 0x7fffffff
	value = ((value ^ salt) * 1103515245 + 12345) & 0x7fffffff
	return value
