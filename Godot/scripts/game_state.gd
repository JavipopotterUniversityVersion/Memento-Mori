## Autoload con el estado global que en Unity vivía en ScriptableObjects
## (StringContainer "Drive"/"Parade"/"Void", Bool "Completed" y el material de post-proceso).
extends Node

signal bool_changed(bool_name: String, value: bool)
signal language_changed(language: String)

## LanguageData de Unity: idiomas además del español (el idioma por defecto).
const LANGUAGES := ["English"]
const SETTINGS_PATH := "user://settings.cfg"

## Idioma actual (PlayerPrefs "Language" en Unity). Se guarda entre partidas.
var language := "Spanish"

const DIALOGUE_DIR := "res://data/dialogues/"

## Material del efecto de pantalla completa (PixelMat en Unity). Se comparte entre escenas
## igual que el asset de Unity, así los cambios de `setMat` persisten al cambiar de escena.
var pixel_material: ShaderMaterial = preload("res://shaders/pixel_post_material.tres")

## StringContainer de Unity: nombre del contenedor -> nombre del diálogo al que apunta.
var containers: Dictionary = {}
## Bool de Unity (Resources/Bools).
var bools: Dictionary = {}

func _ready() -> void:
	reset()
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		language = cfg.get_value("general", "language", "Spanish")

func set_language(value: String) -> void:
	language = value
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("general", "language", value)
	cfg.save(SETTINGS_PATH)
	language_changed.emit(value)

## TextSeterByStringReference: texto de la interfaz según el idioma.
func ui_text(spanish: String, translations: Dictionary) -> String:
	return translations.get(language, spanish)

func reset() -> void:
	containers = {"Drive": "Denial", "Parade": "Bargaining", "Void": "Wrath4"}
	if not bools.has("Completed"):
		bools["Completed"] = false

# --- Diálogos ---------------------------------------------------------------

func has_dialogue(dialogue_name: String) -> bool:
	return ResourceLoader.exists(DIALOGUE_DIR + dialogue_name + ".tres")

func get_dialogue(dialogue_name: String) -> String:
	var path := DIALOGUE_DIR + dialogue_name + ".tres"
	if not ResourceLoader.exists(path):
		push_error("Diálogo no encontrado: %s" % dialogue_name)
		return ""
	return (load(path) as DialogueText).get_text(language)

# --- StringContainer --------------------------------------------------------

func set_container(container: String, dialogue_name: String) -> void:
	containers[container] = dialogue_name

func get_container(container: String) -> String:
	return containers.get(container, "")

## Devuelve el texto del diálogo al que apunta el contenedor.
func get_container_text(container: String) -> String:
	return get_dialogue(get_container(container))

# --- Bool -------------------------------------------------------------------

func get_bool(bool_name: String) -> bool:
	return bools.get(bool_name, false)

func set_bool(bool_name: String, value: bool) -> void:
	if bools.get(bool_name, false) == value:
		return
	bools[bool_name] = value
	bool_changed.emit(bool_name, value)

func toggle_bool(bool_name: String) -> void:
	set_bool(bool_name, not get_bool(bool_name))
