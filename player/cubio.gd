extends CharacterBody3D

const MOTION_SPEED = 150

@export var some_property: bool = false
@export var mouse_sensitivity := 0.002

var pitch := 0.0

@onready var camera: Camera3D = $Target/Camera3D
@onready var gravity := float(-ProjectSettings.get_setting("physics/3d/default_gravity"))
@onready var start_position := position
@onready var mesh: MeshInstance3D = $BoxMesh

const MAX_SPEED = 3.5
const JUMP_SPEED = 6.5
const ACCELERATION = 4
const DECELERATION = 4

func _unhandled_input(event):
	if event is InputEventMouseMotion && is_multiplayer_authority():
		# Yaw (rotate character left/right)
		rotate_y(-event.relative.x * mouse_sensitivity)

		# Pitch (rotate camera up/down)
		pitch -= event.relative.y * mouse_sensitivity
		pitch = clamp(pitch, deg_to_rad(-80), deg_to_rad(80))

		$Target/Camera3D.rotation.x = pitch

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

# Synchronize position to the other peers.
@rpc("unreliable")
func set_pos(pos: Vector3) -> void:
	position = pos

func set_color(color: Color):
	var mat := mesh.get_active_material(0).duplicate()
	mat.albedo_color = color
	mesh.set_surface_override_material(0, mat)

func set_transparency(t: float):
	mesh.transparency = t

func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed(&"exit"):
		get_tree().quit()
	if Input.is_action_just_pressed(&"reset_position") or global_position.y < -6.0:
		# Pressed the reset key or fell off the ground.
		position = start_position
		velocity = Vector3.ZERO
		# We teleported the player on the lines above. Reset interpolation
		# to prevent it from interpolating from the old player position
		# to the new position.
		reset_physics_interpolation()

	var dir := Vector3()
	dir.x = Input.get_axis(&"move_left", &"move_right")
	dir.z = Input.get_axis(&"move_forward", &"move_back")

	# Get the camera's transform basis, but remove the X rotation such
	# that the Y axis is up and Z is horizontal.
	var cam_basis := camera.global_transform.basis
	cam_basis = cam_basis.rotated(cam_basis.x, -cam_basis.get_euler().x)
	dir = cam_basis * dir

	# Is the master of the paddle.
	if is_multiplayer_authority():
		# Using unreliable to make sure position is updated as fast
		# as possible, even if one of the calls is dropped.
		move(dir, delta)
		set_pos.rpc(position)


func move(dir: Vector3, delta: float) -> void:
	# Limit the input to a length of 1. `length_squared()` is faster to check
	# than `length()`.
	if dir.length_squared() > 1:
		dir /= dir.length()

	# Apply gravity.
	velocity.y += delta * gravity

	# Using only the horizontal velocity, interpolate towards the input.
	var hvel := velocity
	hvel.y = 0

	var target := dir * MAX_SPEED
	var acceleration := 0.0
	if dir.dot(hvel) > 0:
		acceleration = ACCELERATION
	else:
		acceleration = DECELERATION

	hvel = hvel.lerp(target, acceleration * delta)

	# Assign hvel's values back to velocity, and then move.
	velocity.x = hvel.x
	velocity.z = hvel.z
	# TODO: This information should be set to the CharacterBody properties instead of arguments: , Vector3.UP
	# TODO: Rename velocity to linear_velocity in the rest of the script.
	move_and_slide()

	# TODO: This information should be set to the CharacterBody properties instead of arguments.
	# Jumping code. is_on_floor() must come after move_and_slide().
	if is_on_floor() and Input.is_action_pressed(&"jump"):
		velocity.y = JUMP_SPEED


func _on_tcube_body_entered(body: PhysicsBody3D) -> void:
	if body == self:
		$WinText.show()
