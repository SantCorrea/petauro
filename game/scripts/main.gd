extends Node3D

@export var save_path: String = SaveGame.DEFAULT_PATH

@onready var player: CharacterBody3D = $Player
@onready var streamer: WorldStreamer = $WorldStreamer
@onready var interaction: InteractionController = $InteractionController
@onready var status_label: Label = $HUD/StatusLabel

var inventory: Inventory = Inventory.new()
var state: WorldState = WorldState.new()
var message: String = ""
var _hud_timer: float = 0.0
var _frame_ms: float = 0.0


func _ready() -> void:
	var saved: Dictionary = SaveGame.load(save_path)
	if saved.is_empty():
		state.seed = streamer.world_seed
	else:
		state.load_data(saved)
		inventory.load_data(saved["inventory"])
	player.position = _saved_position(saved)
	streamer.configure(player, state)
	interaction.configure(player, streamer, state, inventory)
	interaction.collected.connect(_on_collected)
	status_label.add_theme_color_override("font_outline_color", Color(0.04, 0.07, 0.05))
	status_label.add_theme_constant_override("outline_size", 5)
	_update_hud()


func _process(delta: float) -> void:
	_frame_ms = lerpf(_frame_ms, delta * 1000.0, 0.1)
	_hud_timer -= delta
	if _hud_timer <= 0.0:
		_hud_timer = 0.25
		_update_hud()


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.is_echo():
		return
	if event.keycode == KEY_F6 or event.physical_keycode == KEY_F6:
		message = "Partida guardada" if SaveGame.save(state, inventory, save_path, player.global_position) else "No se pudo guardar"
		_update_hud()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_F9 or event.physical_keycode == KEY_F9:
		var saved: Dictionary = SaveGame.load(save_path)
		if saved.is_empty():
			message = "No hay partida guardada"
		else:
			var previous_seed: int = state.seed
			state.load_data(saved)
			inventory.load_data(saved["inventory"])
			player.position = _saved_position(saved)
			player.velocity = Vector3.ZERO
			if previous_seed != state.seed:
				streamer.reset_regions()
			else:
				streamer.refresh_collected_resources()
			message = "Partida cargada"
		_update_hud()
		get_viewport().set_input_as_handled()


func _on_collected(kind: String) -> void:
	message = "Recogido: %s" % _kind_name(kind)
	_update_hud()


func _spawn_position() -> Vector3:
	var center: float = float(streamer.region_size) * 0.5
	return Vector3(center, RegionGenerator.height_at(state.seed, center, center) + 2.0, center)


func _saved_position(saved: Dictionary) -> Vector3:
	var coordinates: Variant = saved.get("player_position", [])
	if coordinates is Array and coordinates.size() == 3:
		return Vector3(float(coordinates[0]), float(coordinates[1]), float(coordinates[2]))
	return _spawn_position()


func _kind_name(kind: String) -> String:
	match kind:
		"insects": return "insectos"
		"seeds": return "semillas"
		"materials": return "materiales"
	return kind


func _update_hud() -> void:
	var prompt: String = ""
	var nearby: ResourcePickup = streamer.get_nearest_resource(player.global_position + Vector3.UP, InteractionController.REACH)
	if nearby != null:
		prompt = " | E: recoger %s" % _kind_name(nearby.kind)
	status_label.text = "WASD: mover  Ratón: cámara  Espacio: saltar%s\nInsectos: %d  Semillas: %d  Materiales: %d\nRegiones: %d  Generadas: %d  Datos: %.1f ms  Malla: %.1f ms  Fotograma: %.1f ms\nF6: guardar  F9: cargar  Esc: liberar ratón  Semilla: %d\n%s" % [
		prompt,
		inventory.get_count("insects"), inventory.get_count("seeds"), inventory.get_count("materials"),
		streamer.active_count(), streamer.generated_count, streamer.last_generation_ms, streamer.last_build_ms, _frame_ms,
		state.seed, message,
	]
