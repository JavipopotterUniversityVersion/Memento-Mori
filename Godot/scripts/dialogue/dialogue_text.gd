## Equivalente al ScriptableObject `String` de Unity: un bloque de texto de diálogo.
## En la rama Rig-tests cada String guarda el texto en español y sus traducciones.
class_name DialogueText
extends Resource

## Texto en español (idioma por defecto).
@export_multiline var text: String = ""
## Traducción al inglés.
@export_multiline var text_en: String = ""

## Devuelve el texto en el idioma pedido. Si falta la traducción se usa el español.
func get_text(language: String) -> String:
	if language == "English" and text_en != "":
		return text_en
	return text
