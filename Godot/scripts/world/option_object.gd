## Port de OptionObject.cs: una opción de respuesta flotante.
class_name OptionObject
extends Node3D

@export var dialogue_name := ""
@export var label: Label3D
@export var mesh: MeshInstance3D
@export var hover_color := Color(1, 1, 1, 1)
@export var normal_color := Color(0.4037736, 0.4037736, 0.4037736, 0.43137255)

var _material: StandardMaterial3D
var _player: Node3D

func _ready() -> void:
	_material = (mesh.get_active_material(0) as StandardMaterial3D).duplicate()
	mesh.material_override = _material
	on_exit()

func set_option(text: String, target_dialogue: String) -> void:
	dialogue_name = target_dialogue
	label.text = text

func on_hover() -> void:
	_material.albedo_color = hover_color

func on_exit() -> void:
	_material.albedo_color = normal_color

## LookTowardsPlayer (invert = false, xFollow = true) del prefab _opt.
func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D
		if _player == null:
			return
	var direction := _player.global_position - global_position
	if direction.length_squared() < 0.000001 or absf(direction.normalized().y) > 0.999:
		return
	look_at(_player.global_position, Vector3.UP)
