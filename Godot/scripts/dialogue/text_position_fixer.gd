## Port de TextPositionFixer.cs: coloca el bocadillo (ch0) en la posición de pantalla
## del origen (la boca de Mori) y lo deja quieto si se sale de los márgenes.
extends Node

@export var text: Control
@export var origin: Node3D
## Margen en coordenadas de viewport centradas (-0.5..0.5).
@export var margin := Vector2(0.45, 0.3)
## Pivote del texto (Unity: abajo-derecha = (1, 0) con Y hacia arriba).
@export var pivot := Vector2(1, 0)

func _process(_delta: float) -> void:
	if text == null or origin == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(origin.global_position):
		return
	var view_size := text.get_viewport_rect().size
	var screen := cam.unproject_position(origin.global_position)
	# unproject_position devuelve píxeles de la ventana; se pasan a coordenadas del canvas (1920x1080).
	var win := Vector2(get_viewport().get_visible_rect().size)
	var vp := screen / win - Vector2(0.5, 0.5)
	var target := (vp + Vector2(0.5, 0.5)) * view_size
	var size := text.size
	var new_pos := target - Vector2(pivot.x * size.x, (1.0 - pivot.y) * size.y)
	var pos := text.position
	if absf(vp.x) <= margin.x:
		pos.x = new_pos.x
	if absf(vp.y) <= margin.y:
		pos.y = new_pos.y
	text.position = pos
