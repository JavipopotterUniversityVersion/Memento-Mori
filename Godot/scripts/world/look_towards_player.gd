## Port de LookTowardsPlayer.cs.
extends Node3D

@export var invert := true
@export var x_follow := false

var _player: Node3D

func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player") as Node3D

func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D
		if _player == null:
			return
	var direction := _player.global_position - global_position
	if invert:
		direction = -direction
	if direction.length_squared() < 0.000001:
		return
	# Unity LookRotation apunta +Z hacia direction; en Godot el "forward" equivalente es -Z.
	var target := global_position + direction
	if not x_follow:
		target.y = global_position.y
	if absf(direction.normalized().dot(Vector3.UP)) > 0.999:
		return
	look_at(target, Vector3.UP)
