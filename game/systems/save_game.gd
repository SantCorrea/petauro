extends RefCounted
class_name SaveGame

const VERSION: int = 1
const DEFAULT_PATH: String = "user://petauro_save.json"


static func save(state: WorldState, inventory: Inventory, path: String = DEFAULT_PATH, player_position: Vector3 = Vector3.ZERO) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	var data: Dictionary = {
		"version": VERSION,
		"seed": state.seed,
		"collected": state.collected_list(),
		"inventory": inventory.to_data(),
		"player_position": [player_position.x, player_position.y, player_position.z],
	}
	file.store_string(JSON.stringify(data))
	file.close()
	return true


static func load(path: String = DEFAULT_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		return {}
	var data: Dictionary = parsed
	if int(data.get("version", 0)) != VERSION:
		return {}
	if not data.get("inventory", {}) is Dictionary:
		return {}
	if not data.get("collected", []) is Array:
		return {}
	return data
