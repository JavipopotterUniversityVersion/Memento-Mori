## Raíz de Mori (Mori.prefab). En la rama Rig-tests el sprite 2D está desactivado y Mori es
## el modelo 3D hijo (MoriController). Este nodo mantiene la animación de "respirar",
## takePosition, las opciones y, en CarStop, el LookTowardsPlayer que se añadía en la escena.
extends Node3D

@export var look_at_player := false
@export var controller: MoriController

func _process(_delta: float) -> void:
	if not look_at_player:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	# LookRotation(-(cam - pos)) de Unity con el eje -Z de Godot: se mira al punto opuesto.
	var target := global_position - (cam.global_position - global_position)
	target.y = global_position.y
	if target.distance_squared_to(global_position) > 0.000001:
		look_at(target, Vector3.UP)
