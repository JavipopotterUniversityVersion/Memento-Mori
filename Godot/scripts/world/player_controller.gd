## Port de PlayerController.cs (movimiento WASD). No se usa en ninguna escena del juego,
## igual que en Unity, pero se mantiene por si hace falta.
extends CharacterBody3D

@export var speed := 12.0

func _physics_process(_delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var move := (global_basis.x * input.x + global_basis.z * input.y)
	move.y = 0.0
	velocity = move.normalized() * speed
	move_and_slide()
