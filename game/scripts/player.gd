extends CharacterBody3D

@export var move_speed: float = 5.0
@export var jump_speed: float = 4.8
@export var mouse_sensitivity: float = 0.003

@onready var visual: Node3D = $Visual
@onready var camera_yaw: Node3D = $CameraYaw
@onready var camera_pitch: Node3D = $CameraYaw/CameraPitch
@onready var spring_arm: SpringArm3D = $CameraYaw/CameraPitch/SpringArm3D
@onready var follow_camera: Camera3D = $CameraYaw/CameraPitch/SpringArm3D/Camera3D
@onready var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))


func _ready() -> void:
	spring_arm.add_excluded_object(get_rid())
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_apply_mouse_look(event.relative)


func _apply_mouse_look(relative_motion: Vector2) -> void:
	camera_yaw.rotation.y -= relative_motion.x * mouse_sensitivity
	camera_pitch.rotation.x = clampf(
		camera_pitch.rotation.x - relative_motion.y * mouse_sensitivity, -1.1, 0.35
	)


func _physics_process(delta: float) -> void:
	if is_on_floor():
		if Input.is_action_just_pressed("jump"):
			velocity.y = jump_speed
		elif velocity.y < 0.0:
			velocity.y = 0.0
	else:
		velocity.y -= gravity * delta

	var input_axis: Vector2 = Input.get_vector(
		"move_left", "move_right", "move_forward", "move_back"
	)
	var move_direction: Vector3 = (
		follow_camera.global_basis.x * input_axis.x
		+ follow_camera.global_basis.z * input_axis.y
	)
	move_direction.y = 0.0
	move_direction = move_direction.normalized()

	velocity.x = move_direction.x * move_speed
	velocity.z = move_direction.z * move_speed
	if move_direction.length_squared() > 0.0:
		visual.rotation.y = atan2(-move_direction.x, -move_direction.z)

	move_and_slide()
