extends Node3D
class_name ResourcePickup

var resource_id: String
var kind: String


func configure(data: Dictionary) -> void:
	resource_id = String(data["id"])
	kind = String(data["kind"])
	name = "Pickup_%s" % resource_id.replace(":", "_")
	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 0.22 if kind == "materials" else 0.16
	mesh.height = mesh.radius * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	var material: StandardMaterial3D = StandardMaterial3D.new()
	match kind:
		"insects":
			material.albedo_color = Color(0.96, 0.78, 0.18)
			material.emission_enabled = true
			material.emission = Color(0.55, 0.35, 0.04)
		"seeds":
			material.albedo_color = Color(0.59, 0.3, 0.12)
		"materials":
			material.albedo_color = Color(0.55, 0.57, 0.5)
	mesh.material = material
	mesh_instance.mesh = mesh
	add_child(mesh_instance)
