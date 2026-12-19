## Port de DialogueInterpreter.cs.
## Lee diálogos con el mismo formato que en Unity: líneas separadas por "---" y comandos <cmd:arg>.
## Comandos: c, pitch, event, w, dialogue, opt, channel, load, iload, set, play, stop,
## stopOnLoad, charTime, setMat, setMatColor, setMatBool, Bool (y setBool), bool, if.
class_name DialogueInterpreter
extends Node

## Se emite con <opt:...>; lo escucha OptionManager.
signal options_requested(options: String)
## Se emite con <event:nombre>; cada escena conecta los eventos propios (mori, takePosition, bye_mori...).
signal dialogue_event(event_name: String)
signal char_written

## Etiquetas de texto por canal (ch0 = bocadillo de Mori, ch1 = narrador a pantalla completa).
@export var channels: Array[Label] = []
@export var time_between_chars := 0.035
@export var time_between_lines := 1.0
## Mori 3D (MoriController): poses <c:...>, caras <f:...>, ojos <e:...> y boca al hablar.
@export var mori: MoriController
## LineGuide (la línea que une a Mori con el texto). En Unity estaba desactivado en el prefab.
@export var line_guide: Node3D
## Contenedor (GameState.containers) que se reproduce al entrar en la escena. Vacío = ninguno.
@export var start_container := ""

const COLORS := {
	"red": Color(0.85490197, 0.5647059, 0.56078434, 1),
	"blue": Color(0.42229262, 0.5831496, 0.86415094, 1),
	"yellow": Color(0.86415094, 0.77243483, 0.33750796, 1),
	"white": Color(1, 1, 1, 1),
}

var channel_index := 0
var _stop := false
var _dialogue_cache := ""
var _local_bools: Dictionary = {}
var _run_id := 0
var _wait_time := 1.0

var materials: Dictionary = {}

func _ready() -> void:
	materials = {"pixel": GameState.pixel_material}
	if start_container != "":
		# Igual que DialogueEvoker (EventOnEnable): empieza en cuanto se carga la escena.
		start_dialogue_container.call_deferred(start_container)

func _current_label() -> Label:
	return channels[channel_index] if channel_index < channels.size() else null

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart_dialogue") and _dialogue_cache != "":
		start_dialogue_text(_dialogue_cache)

func continue_dialogue() -> void:
	_stop = false

func start_dialogue(dialogue_name: String) -> void:
	start_dialogue_text(GameState.get_dialogue(dialogue_name))

func start_dialogue_container(container: String) -> void:
	start_dialogue_text(GameState.get_container_text(container))

func start_dialogue_text(dialogue: String) -> void:
	_run_id += 1
	_stop = false
	_run(dialogue, _run_id)

func _skipping() -> bool:
	return Input.is_action_pressed("skip_dialogue")

func _wait(seconds: float, id: int) -> bool:
	if not is_inside_tree():
		return false  # la escena se ha descargado: se corta el diálogo
	if _skipping():
		await get_tree().process_frame
	else:
		await get_tree().create_timer(seconds, false).timeout
	return id == _run_id and is_inside_tree()

## Convierte una línea en segmentos de texto y comandos. Resuelve <if:x>...</x> con los bools locales.
func _parse_line(line: String) -> Array:
	var segments: Array = []
	var i := 0
	var buffer := ""
	var skipping_until := ""
	while i < line.length():
		var ch := line[i]
		if ch == "<":
			var close := line.find(">", i)
			if close == -1:
				buffer += ch
				i += 1
				continue
			var tag := line.substr(i + 1, close - i - 1)
			i = close + 1
			if skipping_until != "":
				if tag == "/" + skipping_until:
					skipping_until = ""
				continue
			if tag.begins_with("/"):
				continue
			if tag.begins_with("if:"):
				var key := tag.substr(3)
				if not _local_bools.get(key, false):
					skipping_until = key
				continue
			if buffer != "":
				segments.append({"text": buffer})
				buffer = ""
			segments.append({"cmd": tag})
			continue
		if skipping_until == "":
			buffer += ch
		i += 1
	if buffer != "":
		segments.append({"text": buffer})
	return segments

func _run(dialogue: String, id: int) -> void:
	_local_bools.clear()
	channel_index = 0
	_dialogue_cache = dialogue
	if line_guide:
		line_guide.set("line_enabled", true)
	var lines := dialogue.split("---")
	for raw in lines:
		var label := _current_label()
		var segments := _parse_line(raw.strip_edges())
		var full := ""
		for s in segments:
			if s.has("text"):
				full += s.text
		# Unity hacía Trim() de la línea completa; aquí se quitan los espacios sobrantes de los extremos.
		var lead := full.length() - full.lstrip(" \n\t").length()
		full = full.strip_edges()
		if label:
			label.text = full
			label.visible_characters = 0
		_wait_time = time_between_lines
		var shown := 0
		for s in segments:
			if s.has("cmd"):
				read_command(s.cmd)
				if id != _run_id:
					return
				continue
			var text: String = s.text
			for c in text:
				if lead > 0:
					lead -= 1
					continue
				if shown >= full.length():
					break
				shown += 1
				if label:
					label.visible_characters = shown
				# Rig-tests: el pitido y la boca solo en el canal 0 (Mori) y no con espacios ni puntos.
				if c != " " and c != "\n" and c != "." and not _skipping() and channel_index == 0:
					char_written.emit()
					AudioPerformer.play("Beep")
					if mori:
						mori.talk()
				# Pausa más larga tras un punto (0.2 s) o una coma (0.15 s).
				var delay := time_between_chars
				if shown < full.length():
					if c == ".":
						delay = 0.2
					elif c == ",":
						delay = 0.15
				if not await _wait(delay, id):
					return
		if mori:
			mori.stop_talking()
		while _stop:
			if not is_inside_tree():
				return
			await get_tree().process_frame
			if id != _run_id:
				return
		if not await _wait(_wait_time, id):
			return
	var last := _current_label()
	if last:
		last.visible_characters = 0
	if line_guide:
		line_guide.set("line_enabled", false)

static func _to_float(s: String) -> float:
	# Los diálogos usan coma decimal ("0,5"), como el float.Parse de Unity en español.
	return s.strip_edges().replace(",", ".").to_float()

func read_command(command: String) -> void:
	var parts := command.split(":", true, 1)
	var value := parts[0].strip_edges()
	var arg := parts[1].strip_edges() if parts.size() > 1 else ""
	match value:
		"c":
			if mori:
				mori.set_trigger(arg)
		"f":
			if mori:
				mori.set_current_face(arg)
		"e":
			if mori:
				mori.move_eyes(arg.to_int())
		"pitch":
			# <pitch:Beep/1,5> cambia el pitch central de un SoundPlayer; <pitch:-1> el de la música.
			if "/" in arg:
				var sub := arg.split("/")
				AudioPerformer.set_pitch_center(sub[0], _to_float(sub[1]))
			else:
				MusicManager.set_pitch(_to_float(arg))
		"event":
			_handle_event(arg)
		"w":
			_wait_time = _to_float(arg)
		"dialogue":
			start_dialogue(arg.get_file())
		"opt":
			options_requested.emit(arg)
			_stop = true
		"channel":
			var label := _current_label()
			if label:
				label.text = ""
			channel_index = arg.to_int()
		"load":
			var sub := arg.split("/")
			if sub.size() > 2:
				var cmd := sub[2]
				SceneLoader.load_scene(sub[0], sub[1] == "white", func() -> void: read_command(cmd))
			elif sub.size() > 1:
				SceneLoader.load_scene(sub[0], sub[1] == "white")
			else:
				SceneLoader.load_scene(arg)
		"iload":
			SceneLoader.load_scene_instantly(arg)
		"set":
			var kv := arg.split("=")
			GameState.set_container(kv[0], kv[1])
		"play":
			var sub := arg.split("/")
			var one_shot := true
			if sub.size() > 1:
				one_shot = sub[1].to_int() == 1
			if one_shot:
				AudioPerformer.play(sub[0])
			else:
				AudioPerformer.play_music(sub[0])
		"stop":
			AudioPerformer.stop(arg)
		"stopOnLoad":
			SceneLoader.stop_audio_on_load(arg == "true")
		"charTime":
			time_between_chars = _to_float(arg)
		"setMat":
			var sub := arg.split("/")
			_material(sub[0]).set_shader_parameter(sub[1], _to_float(sub[2]))
		"setMatColor":
			var sub := arg.split("/")
			_material(sub[0]).set_shader_parameter(sub[1], COLORS.get(sub[2], Color.WHITE))
		"setMatBool":
			var sub := arg.split("/")
			_material(sub[0]).set_shader_parameter(sub[1], sub[2] == "true")
		"Bool", "setBool":
			# En Unity Acceptance usa <setBool:...>, que el intérprete original no reconocía.
			var sub := arg.split("/")
			GameState.set_bool(sub[0].get_file(), sub[1] == "true")
		"bool":
			var sub := arg.split("/")
			_local_bools[sub[0]] = sub[1] == "true"
		_:
			push_warning("Comando de diálogo desconocido: %s" % command)

func _material(mat_name: String) -> ShaderMaterial:
	return materials.get(mat_name, GameState.pixel_material)

## Eventos comunes a todas las escenas (los del prefab ---DIALOGUE---).
func _handle_event(event_name: String) -> void:
	match event_name:
		"open_eyes":
			SceneLoader.unfade()
		"close_eyes":
			SceneLoader.fade()
		"silence":
			MusicManager.pause(true)
			SceneLoader.silence()
		"unSilence":
			MusicManager.pause(false)
	dialogue_event.emit(event_name)
