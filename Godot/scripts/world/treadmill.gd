## Port de TreadmillManager.cs: la carretera se desplaza hacia atrás y los tramos
## que salen por detrás se recolocan al final, dando sensación de avance infinito.
extends Node3D

## Número de copias extra del primer hijo.
@export var parts := 15
## Velocidad (m/s). En Unity el movimiento era hacia Vector3.back (-Z Unity = +Z Godot).
@export var speed := 25.0
## Longitud de un tramo en el eje de avance. 0 = se calcula a partir de la malla.
@export var segment_length := 0.0

var _parts: Array[Node3D] = []

func _ready() -> void:
	var first := get_child(0) as Node3D
	if segment_length <= 0.0:
		segment_length = _measure(first)
	_parts.append(first)
	for i in parts:
		var copy := first.duplicate() as Node3D
		add_child(copy)
		copy.position = first.position + Vector3(0, 0, -segment_length * (i + 1))
		_parts.append(copy)

func _measure(node: Node3D) -> float:
	var aabb := AABB()
	var first := true
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var xf := global_transform.affine_inverse() * m.global_transform
		var box := xf * m.get_aabb()
		aabb = box if first else aabb.merge(box)
		first = false
	return maxf(aabb.size.z, 0.1)

func _process(delta: float) -> void:
	for p in _parts:
		p.position.z += speed * delta
	# Como en Unity (localPosition.z < 0): el tramo que pasa por detrás del origen vuelve al final.
	var front := _parts[0]
	if front.position.z > 0.0:
		var tail := _parts[_parts.size() - 1]
		front.position.z = tail.position.z - segment_length
		_parts.remove_at(0)
		_parts.append(front)
