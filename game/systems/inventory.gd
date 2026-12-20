extends RefCounted
class_name Inventory

const KINDS: Array[String] = ["insects", "seeds", "materials"]

var counts: Dictionary = {"insects": 0, "seeds": 0, "materials": 0}


func accepts(kind: String) -> bool:
	return counts.has(kind)


func add(kind: String, amount: int = 1) -> bool:
	if not accepts(kind) or amount <= 0:
		return false
	counts[kind] = int(counts[kind]) + amount
	return true


func get_count(kind: String) -> int:
	return int(counts.get(kind, 0))


func to_data() -> Dictionary:
	return counts.duplicate()


func load_data(data: Dictionary) -> void:
	for kind: String in KINDS:
		counts[kind] = maxi(0, int(data.get(kind, 0)))
