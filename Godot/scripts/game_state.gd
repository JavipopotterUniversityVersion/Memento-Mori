## Autoload con el estado global que en Unity vivía en ScriptableObjects
## (StringContainer "Drive"/"Parade"/"Void", Bool "Completed" y el material de post-proceso).
extends Node

signal bool_changed(bool_name: String, value: bool)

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

func reset() -> void:
	containers = {"Drive": "Denial", "Parade": "Denial2", "Void": "Wrath4"}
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
	return (load(path) as DialogueText).text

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
