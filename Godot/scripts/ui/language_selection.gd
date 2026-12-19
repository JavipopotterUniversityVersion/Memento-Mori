## Port de LanguageSelectionScene + LanguageCanvasHandler.cs (rama Rig-tests): primera escena
## del juego. El primer botón es español y los siguientes, los idiomas de GameState.LANGUAGES.
## Al elegir, guarda el idioma y carga el menú principal.
extends Control

@onready var buttons: Array[Button] = [$Spanish, $English]

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	SceneLoader.unfade()
	AudioPerformer.play_music("CarNoise")
	for b in buttons:
		b.visible = false
	buttons[0].visible = true
	buttons[0].text = "Spanish"
	buttons[0].pressed.connect(_choose.bind("Spanish"))
	for i in GameState.LANGUAGES.size():
		if i + 1 >= buttons.size():
			break
		var lang: String = GameState.LANGUAGES[i]
		buttons[i + 1].visible = true
		buttons[i + 1].text = lang
		buttons[i + 1].pressed.connect(_choose.bind(lang))

func _choose(language: String) -> void:
	GameState.set_language(language)
	SceneLoader.load_scene("MainMenu")
