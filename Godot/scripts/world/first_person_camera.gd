## Port de FirstPersonCameraRotation.cs: rotación de cámara con el ratón, con límites.
extends Node3D

@export_range(0.1, 9.0) var sensitivity := 2.0
## Límite vertical (grados).
@export_range(0.0, 90.0) var y_rotation_limit := 88.0
## Desplazamiento del centro del límite horizontal (grados).
@export_range(0.0, 90.0) var x_rot_offset := 0.0
## Límite horizontal (grados). 90 = sin límite.
@export_range(0.0, 90.0) var x_rotation_limit := 88.0
## Unity: Input.GetAxis("Mouse X") * sensibilidad ≈ píxeles * 0.1 * sensibilidad.
@export var mouse_scale := 0.1

var _rotation := Vector2.ZERO

func _ready() -> void:
	add_to_group("player")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_cursor"):
		var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if captured else Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotation.x += event.relative.x * mouse_scale * sensitivity
		_rotation.y -= event.relative.y * mouse_scale * sensitivity
		_rotation.y = clampf(_rotation.y, -y_rotation_limit, y_rotation_limit)
		if x_rotation_limit != 90.0:
			_rotation.x = clampf(_rotation.x, -x_rotation_limit + x_rot_offset, x_rotation_limit + x_rot_offset)
		_apply()

func _apply() -> void:
	# Unity: AngleAxis(x, up) * AngleAxis(y, left). En Godot (mano derecha) el giro a la derecha es -Y.
	var yaw := Basis(Vector3.UP, deg_to_rad(-_rotation.x))
	var pitch := Basis(Vector3.RIGHT, deg_to_rad(_rotation.y))
	transform.basis = yaw * pitch
