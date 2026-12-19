## Port de MainMenuCanvas.prefab + la escena MainMenu.
## Rig-tests: nuevo diseño, textos traducidos (localized_text.gd) y botón SALIR
## (SceneLoader.Quit: fundido y cerrar el juego).
extends Control

const CHAPTERS := {
	"Denial": ["Drive", "Denial", "CarDrive"],
	"Wrath": ["Drive", "Wrath", "CarDrive"],
	"Bargaining": ["Parade", "Bargaining", "CarStop"],
	"Depression": ["Drive", "Depression", "CarDrive"],
	"Acceptance": ["Drive", "Acceptance", "CarDrive"],
}

@onready var main_panel: Control = $Main
@onready var chapters_panel: Control = $Chapters
@onready var mori_image: Control = $Mori

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	SceneLoader.unfade()
	MusicManager.play_song("MenuTheme")
	AudioPerformer.play_music("CarNoise")
	chapters_panel.visible = false
	$Main/Start.pressed.connect(_load_chapter.bind("Denial"))
	$Main/Chapters.pressed.connect(_show_chapters.bind(true))
	$Main/Exit.pressed.connect(SceneLoader.quit)
	$Chapters/GoBack.pressed.connect(_show_chapters.bind(false))
	for chapter in CHAPTERS:
		($Chapters.get_node(chapter) as Button).pressed.connect(_load_chapter.bind(chapter))
	mori_image.visible = GameState.get_bool("Completed")
	GameState.bool_changed.connect(func(n: String, v: bool) -> void:
		if n == "Completed":
			mori_image.visible = v)

func _show_chapters(show: bool) -> void:
	main_panel.visible = not show
	chapters_panel.visible = show

func _load_chapter(chapter: String) -> void:
	var c: Array = CHAPTERS[chapter]
	GameState.set_container(c[0], c[1])
	AudioPerformer.stop("CarNoise")
	SceneLoader.load_scene(c[2])
