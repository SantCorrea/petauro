extends Node3D
class_name RegionView

var pickups: Dictionary = {}
var _resource_records: Array = []
var _origin_x: float = 0.0
var _origin_z: float = 0.0


func build(data: Dictionary, collected_ids: Dictionary) -> void:
	_build_terrain(data)
	_build_trees(data)
	var region_size: int = int(data["region_size"])
	var coord: Vector2i = data["coord"]
	_origin_x = float(coord.x * region_size)
	_origin_z = float(coord.y * region_size)
	_resource_records = data["resources"]
	sync_pickups(collected_ids)


func sync_pickups(collected_ids: Dictionary) -> void:
	for resource_id in pickups.keys():
		if collected_ids.has(resource_id):
			remove_pickup(String(resource_id))
	for record in _resource_records:
		var resource_id: String = String(record["id"])
		if collected_ids.has(resource_id) or pickups.has(resource_id):
			continue
		var pickup: ResourcePickup = ResourcePickup.new()
		pickup.configure(record)
		pickup.position = Vector3(float(record["x"]) - _origin_x, float(record["y"]) + 0.35, float(record["z"]) - _origin_z)
		add_child(pickup)
		pickups[resource_id] = pickup


func remove_pickup(resource_id: String) -> void:
	if not pickups.has(resource_id):
		return
	var pickup: ResourcePickup = pickups[resource_id]
	pickups.erase(resource_id)
	pickup.queue_free()


func _build_terrain(data: Dictionary) -> void:
	var cells: int = int(data["cells"])
	var region_size: int = int(data["region_size"])
	var heights: PackedFloat32Array = data["heights"]
	var normals: PackedVector3Array = data["normals"]
	var step: float = float(region_size) / float(cells)
	var vertices: PackedVector3Array = PackedVector3Array()
	var indices: PackedInt32Array = PackedInt32Array()
	vertices.resize((cells + 1) * (cells + 1))
	for z in range(cells + 1):
		for x in range(cells + 1):
			var index: int = z * (cells + 1) + x
			var local_x: float = float(x) * step
			var local_z: float = float(z) * step
			vertices[index] = Vector3(local_x, heights[index], local_z)
	for z in range(cells):
		for x in range(cells):
			var a: int = z * (cells + 1) + x
			var b: int = a + 1
			var c: int = a + cells + 1
			var d: int = c + 1
			# Godot's front faces use clockwise winding when seen from above.
			indices.append_array(PackedInt32Array([a, b, c, b, d, c]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.28, 0.41, 0.25)
	mesh.surface_set_material(0, material)
	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	mesh_instance.mesh = mesh
	add_child(mesh_instance)
	var ground: StaticBody3D = StaticBody3D.new()
	var collision: CollisionShape3D = CollisionShape3D.new()
	var terrain_shape: ConcavePolygonShape3D = mesh.create_trimesh_shape()
	collision.shape = terrain_shape
	ground.add_child(collision)
	add_child(ground)


func _build_trees(data: Dictionary) -> void:
	var trees: Array = data["trees"]
	var coord: Vector2i = data["coord"]
	var region_size: int = int(data["region_size"])
	var origin_x: float = float(coord.x * region_size)
	var origin_z: float = float(coord.y * region_size)
	for kind in range(2):
		var matching: Array[Dictionary] = []
		for tree in trees:
			if int(tree["kind"]) == kind:
				matching.append(tree)
		if matching.is_empty():
			continue
		var trunk_mesh: CylinderMesh = CylinderMesh.new()
		trunk_mesh.top_radius = 0.5
		trunk_mesh.bottom_radius = 0.65
		trunk_mesh.height = 1.0
		trunk_mesh.radial_segments = 6
		var wood: StandardMaterial3D = StandardMaterial3D.new()
		wood.albedo_color = Color(0.55, 0.45, 0.33) if kind == 0 else Color(0.43, 0.34, 0.23)
		trunk_mesh.material = wood
		var crown_mesh: SphereMesh = SphereMesh.new()
		crown_mesh.radius = 0.5
		crown_mesh.height = 1.0
		crown_mesh.radial_segments = 8
		crown_mesh.rings = 4
		var foliage: StandardMaterial3D = StandardMaterial3D.new()
		foliage.albedo_color = Color(0.38, 0.54, 0.48) if kind == 0 else Color(0.46, 0.51, 0.28)
		crown_mesh.material = foliage
		var trunks: MultiMesh = _new_multimesh(trunk_mesh, matching.size())
		var crowns: MultiMesh = _new_multimesh(crown_mesh, matching.size())
		for i in range(matching.size()):
			var tree: Dictionary = matching[i]
			var scale_value: float = float(tree["scale"])
			var trunk_height: float = (13.0 if kind == 0 else 9.5) * scale_value
			var trunk_width: float = (1.25 if kind == 0 else 1.6) * scale_value
			var crown_width: float = (6.0 if kind == 0 else 8.5) * scale_value
			var crown_height: float = (4.5 if kind == 0 else 2.8) * scale_value
			var local_x: float = float(tree["x"]) - origin_x
			var local_z: float = float(tree["z"]) - origin_z
			var ground_y: float = float(tree["y"])
			trunks.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(trunk_width, trunk_height, trunk_width)), Vector3(local_x, ground_y + trunk_height * 0.5, local_z)))
			crowns.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(crown_width, crown_height, crown_width)), Vector3(local_x, ground_y + trunk_height + crown_height * 0.3, local_z)))
			_add_trunk_collision(local_x, ground_y, local_z, trunk_height, trunk_width * 0.55)
		var trunk_view: MultiMeshInstance3D = MultiMeshInstance3D.new()
		trunk_view.multimesh = trunks
		add_child(trunk_view)
		var crown_view: MultiMeshInstance3D = MultiMeshInstance3D.new()
		crown_view.multimesh = crowns
		add_child(crown_view)


func _new_multimesh(mesh: Mesh, count: int) -> MultiMesh:
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = count
	return multimesh


func _add_trunk_collision(x: float, ground_y: float, z: float, height: float, radius: float) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = Vector3(x, ground_y + height * 0.5, z)
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
