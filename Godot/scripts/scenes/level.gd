## Lógica común de las escenas jugables (CarDrive, CarStop, Void).
## Sustituye a los objetos PlayMusic / UnFadeOnEnable y a los eventos de escena del
## DialogueInterpreter que en Unity se configuraban en el inspector.
extends Node3D

## Canción de MusicManager que suena al entrar (vacío = ninguna).
@export var song := ""
## Ruido del coche (SoundPlayer "CarNoise" de AudioPerformer).
@export var car_noise := false
@export var dialogue: DialogueInterpreter
## Mori de la escena (raíz de mori.tscn; el modelo 3D con MoriController es su hijo Mori3D).
@export var mori: Node3D
## Nodo al que se pega el bocadillo de texto (vacío = el "_start" de Mori).
@export var text_origin: Node3D
## Fundido de entrada (UnFadeOnEnable). En Void estaba desactivado.
@export var unfade_on_enter := true
## Puerta del coche que se abre (CarStop). Ruta relativa a esta escena.
@export var open_door: NodePath
@export var door_angle := -68.0

func _ready() -> void:
	if unfade_on_enter:
		SceneLoader.unfade()
	else:
		SceneLoader.clear()
	var door := get_node_or_null(open_door) as Node3D
	if door:
		door.rotation = Vector3(0, 0, deg_to_rad(door_angle))
	if song != "":
		MusicManager.play_song(song)
	if car_noise:
		AudioPerformer.play_music("CarNoise")
	if dialogue == null:
		return
	dialogue.dialogue_event.connect(_on_dialogue_event)
	if mori:
		var controller: MoriController = mori.get("controller")
		if controller == null:
			controller = mori.find_child("Mori3D", true, false) as MoriController
		dialogue.mori = controller
		var options := mori.get_node_or_null("Options")
		if options and options.has_method("set_interpreter"):
			options.set_interpreter(dialogue)
		var fixer := dialogue.get_node_or_null("TextPositionFixer")
		if fixer:
			fixer.origin = text_origin if text_origin else mori.get_node_or_null("_start")
		var guide := dialogue.get_node_or_null("LineGuide")
		if guide:
			guide.start = mori.get_node_or_null("_start")

func _mori_anim() -> AnimationPlayer:
	return mori.get_node_or_null("AnimationPlayer") as AnimationPlayer if mori else null

## Eventos <event:...> propios de cada escena.
func _on_dialogue_event(event_name: String) -> void:
	match event_name:
		"bye_mori":
			if mori:
				mori.visible = false
				mori.process_mode = Node.PROCESS_MODE_DISABLED
		"takePosition":
			# Mori-Move.anim: Mori se coloca delante del coche. La animación fija la rotación,
			# así que deja de mirar al jugador.
			if "look_at_player" in mori:
				mori.look_at_player = false
			var anim := _mori_anim()
			if anim:
				anim.play(event_name)
		"mori":
			# En Rig-tests el estado "mori" (caída) se quitó del Animator: la caída va con <c:FALL>.
			pass
