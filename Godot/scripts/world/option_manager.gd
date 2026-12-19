## Port de OptionManager.cs: coloca las opciones en círculo alrededor de Mori y
## detecta con un rayo desde el centro de la cámara cuál se mira y se pulsa.
extends Node3D

@export var interpreter: DialogueInterpreter
@export var center: Node3D
@export var options_distance := 0.4
@export var options_speed := 5.0
## Capa física de las opciones (Unity: TopLayer, bit 6).
@export_flags_3d_physics var target_layer := 1 << 6

var _options: Array[OptionObject] = []
var _last: OptionObject
var _tweens: Dictionary = {}

func _ready() -> void:
	for c in find_children("*", "OptionObject", true, false):
		_options.append(c as OptionObject)
	for o in _options:
		o.visible = false
		_set_collision(o, false)
	if interpreter:
		interpreter.options_requested.connect(set_options)

func set_interpreter(value: DialogueInterpreter) -> void:
	if interpreter and interpreter.options_requested.is_connected(set_options):
		interpreter.options_requested.disconnect(set_options)
	interpreter = value
	interpreter.options_requested.connect(set_options)

func _set_collision(o: OptionObject, enabled: bool) -> void:
	for body in o.find_children("*", "CollisionObject3D", true, false):
		(body as CollisionObject3D).collision_layer = target_layer if enabled else 0

func _physics_process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var from := cam.global_position
	var to := from + (-cam.global_basis.z) * 1000.0
	var query := PhysicsRayQueryParameters3D.create(from, to, target_layer)
	query.collide_with_areas = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var opt: OptionObject = null
	if hit:
		var n: Node = hit.collider
		while n and not (n is OptionObject):
			n = n.get_parent()
		opt = n as OptionObject
	if opt and opt.visible:
		if _last and _last != opt:
			_last.on_exit()
		opt.on_hover()
		_last = opt
		if Input.is_action_just_pressed("select_option"):
			if opt.dialogue_name != "follow":
				interpreter.start_dialogue(opt.dialogue_name)
			interpreter.continue_dialogue()
			for o in _options:
				o.visible = false
				_set_collision(o, false)
	elif _last:
		_last.on_exit()
		_last = null

func set_options(input_options: String) -> void:
	var opts := input_options.split(",")
	var angle := TAU / opts.size()
	# Mismo cálculo que en Unity: dirección "forward"/"up" del objeto en el mundo usadas como offset local.
	var forward := -global_basis.z.normalized()
	var up := global_basis.y.normalized()
	for i in mini(opts.size(), _options.size()):
		var parts := opts[i].split("/", true, 1)
		var target_dialogue := parts[1].strip_edges() if parts.size() > 1 else "follow"
		_options[i].set_option(parts[0].strip_edges(), target_dialogue)
		var target := (forward * cos(angle * i + PI) + up * sin(angle * i + PI)) * options_distance + center.position
		_animate(_options[i], target)

func _animate(option: OptionObject, target: Vector3) -> void:
	option.visible = true
	_set_collision(option, true)
	option.position = center.position
	if _tweens.has(option) and is_instance_valid(_tweens[option]):
		(_tweens[option] as Tween).kill()
	var t := create_tween()
	_tweens[option] = t
	t.tween_property(option, "position", target, 1.2 / maxf(options_speed, 0.01) * 2.0) \
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
