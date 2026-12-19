## Port de MenuHandler.cs + Menu.prefab: Esc abre/cierra el menú de pausa.
extends CanvasLayer

@onready var root: Control = $Root

var _prev_mouse := Input.MOUSE_MODE_CAPTURED

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root.visible = false
	$Root/Resume.pressed.connect(toggle)
	$Root/MainMenu.pressed.connect(_on_main_menu)

func _unhandled_input(event: InputEvent) -> void:
	# MenuHandler (Rig-tests): Esc no hace nada mientras se carga una escena.
	if event.is_action_pressed("pause") and not SceneLoader.is_loading():
		toggle()
		get_viewport().set_input_as_handled()

func toggle() -> void:
	var paused := not root.visible
	root.visible = paused
	get_tree().paused = paused
	MusicManager.pause(paused)
	if paused:
		_prev_mouse = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = _prev_mouse

func _on_main_menu() -> void:
	AudioPerformer.stop("CarNoise")
	SceneLoader.load_scene("MainMenu")
