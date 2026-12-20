extends RefCounted
class_name WorldState

var seed: int = 12345
var collected_ids: Dictionary = {}


func try_collect(resource_id: String, kind: String, inventory: Inventory) -> bool:
	if resource_id.is_empty() or collected_ids.has(resource_id) or not inventory.accepts(kind):
		return false
	if not inventory.add(kind):
		return false
	collected_ids[resource_id] = true
	return true


func collected_list() -> Array[String]:
	var result: Array[String] = []
	for resource_id: String in collected_ids:
		result.append(resource_id)
	result.sort()
	return result


func load_data(data: Dictionary) -> void:
	seed = int(data.get("seed", seed))
	collected_ids.clear()
	var ids: Variant = data.get("collected", [])
	if ids is Array:
		for resource_id: Variant in ids:
			if resource_id is String and not resource_id.is_empty():
				collected_ids[resource_id] = true
