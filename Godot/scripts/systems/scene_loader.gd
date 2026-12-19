## Port de SceneLoader. En Unity cada escena tenía su propia imagen de fundido;
## aquí hay una sola capa global (autoload) que sobrevive a los cambios de escena.
extends CanvasLayer

const SCENES := {
	"languageselection": "res://scenes/language_selection.tscn",
	"languageselectionscene": "res://scenes/language_selection.tscn",
	"mainmenu": "res://scenes/main_menu.tscn",
	"cardrive": "res://scenes/car_drive.tscn",
	"carstop": "res://scenes/car_stop.tscn",
	"void": "res://scenes/void.tscn",
}

@onready var fade_rect: ColorRect = $Fade

var _stop_audio_on_load := true
var _tween: Tween
var _loading := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	fade_rect.color = Color(0, 0, 0, 0)

func stop_audio_on_load(stop: bool) -> void:
	_stop_audio_on_load = stop

func scene_path(scene_name: String) -> String:
	return SCENES.get(scene_name.to_lower().replace("_", ""), scene_name)

## LoadScene(scene, white, action): fundido de 1 s (tiempo real), espera 1 s y cambia de escena.
func load_scene(scene_name: String, white: bool = false, action: Callable = Callable()) -> void:
	if _loading:
		return
	_loading = true
	var c := Color.WHITE if white else Color.BLACK
	fade_rect.color = Color(c.r, c.g, c.b, fade_rect.color.a if fade_rect.color.a > 0.0 else 0.0)
	_kill()
	_tween = create_tween()
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_property(fade_rect, "color:a", 1.0, 1.0)
	await _tween.finished
	if _stop_audio_on_load:
		AudioPerformer.stop_all()
	await get_tree().create_timer(1.0, true, false, true).timeout
	if action.is_valid():
		action.call()
	_change(scene_name)

func is_loading() -> bool:
	return _loading

## SceneLoader.Quit() (Rig-tests): fundido a negro y cerrar el juego.
func quit() -> void:
	if _loading:
		return
	_loading = true
	_kill()
	fade_rect.color = Color(0, 0, 0, fade_rect.color.a)
	_tween = create_tween()
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_property(fade_rect, "color:a", 1.0, 1.0)
	await _tween.finished
	get_tree().quit()

func load_scene_instantly(scene_name: String) -> void:
	if _stop_audio_on_load:
		AudioPerformer.stop_all()
	_change(scene_name)

func _change(scene_name: String) -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	_loading = false
	get_tree().change_scene_to_file(scene_path(scene_name))

## Unfade(): de opaco a transparente en 1 s (lo llamaba UnFadeOnEnable al cargar cada escena).
func unfade() -> void:
	_kill()
	fade_rect.color = Color(0, 0, 0, 1)
	_tween = create_tween()
	_tween.tween_property(fade_rect, "color:a", 0.0, 1.0)

## Fade(): de transparente a opaco en 1 s ("close_eyes").
func fade() -> void:
	_kill()
	var c := fade_rect.color
	fade_rect.color = Color(c.r, c.g, c.b, 0.0)
	_tween = create_tween()
	_tween.tween_property(fade_rect, "color:a", 1.0, 1.0)

func silence() -> void:
	AudioPerformer.stop_all()

func _kill() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()

## Quita el fundido al instante (escenas sin UnFadeOnEnable, como Void).
func clear() -> void:
	_kill()
	fade_rect.color = Color(0, 0, 0, 0)
