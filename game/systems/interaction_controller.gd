extends Node
class_name InteractionController

signal collected(kind: String)

const REACH: float = 2.6

var player: Node3D
var streamer: WorldStreamer
var state: WorldState
var inventory: Inventory


func configure(target: Node3D, world_streamer: WorldStreamer, world_state: WorldState, player_inventory: Inventory) -> void:
	player = target
	streamer = world_streamer
	state = world_state
	inventory = player_inventory


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("collect") or event.is_echo():
		return
	if player == null or streamer == null:
		return
	var pickup: ResourcePickup = streamer.get_nearest_resource(player.global_position + Vector3.UP, REACH)
	if pickup == null:
		return
	if state.try_collect(pickup.resource_id, pickup.kind, inventory):
		streamer.remove_resource(pickup.resource_id)
		collected.emit(pickup.kind)
