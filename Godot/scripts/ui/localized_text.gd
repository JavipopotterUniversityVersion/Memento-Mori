## Port de TextSeterByStringReference.cs: pone el texto de un Label/Button según el idioma
## (GameState.language). `spanish` es el valor por defecto; `english` la traducción.
extends Control

@export var spanish := ""
@export var english := ""

func _ready() -> void:
	_apply()
	GameState.language_changed.connect(func(_l: String) -> void: _apply())

func _apply() -> void:
	var translations := {}
	if english != "":
		translations["English"] = english
	set("text", GameState.ui_text(spanish, translations))
