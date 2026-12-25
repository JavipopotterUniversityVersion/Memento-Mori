# Memento Mori: migración de Unity a Godot

Proyecto Godot 4 (creado y probado con Godot 4.5.1; abre también en 4.7/4.8). Escena principal: `scenes/language_selection.tscn` (selección de idioma, como en la rama Rig-tests).

## Cómo abrirlo
1. Abre Godot, pulsa **Importar** y elige `project.godot` de esta carpeta.
2. La primera vez Godot importa los modelos, el audio y las texturas (tarda unos segundos).
3. F5 para jugar.

Controles (igual que en Unity): ratón para mirar, clic izquierdo para elegir opción, Esc pausa, T libera el cursor, Tab acelera el texto, R reinicia el diálogo.

## Qué hay en cada sitio
| Unity | Godot |
|---|---|
| Escenas LanguageSelectionScene, MainMenu, CarDrive, CarStop, Void | `scenes/language_selection.tscn`, `scenes/main_menu.tscn`, `car_drive.tscn`, `car_stop.tscn`, `void.tscn` |
| Prefabs (Player, Mori, _opt, Car-Player, Moon, Highway Join Road) | `scenes/prefabs/` |
| ---DIALOGUE--- | `scenes/systems/dialogue.tscn` + `scripts/dialogue/` |
| Menu (pausa) / MainMenuCanvas | `scenes/ui/pause_menu.tscn` / `scenes/main_menu.tscn` |
| ---AUDIO--- (SoundPlayers) y SimpleAudioManager | Autoloads `AudioPerformer` y `MusicManager` |
| StringContainers y Bools (ScriptableObjects) | Autoload `GameState` |
| SceneLoader + UnFadeOnEnable | Autoload `SceneLoader` (un único fundido global) |
| PixelMat (pase full-screen de URP) + Volume | Autoload `PostFX` (shader de pantalla) + `environments/world.tres` |
| Resources/Dialogues/*.txt | `data/dialogues/*.tres` (mismo texto y mismos comandos `<cmd:arg>`) |

Los eventos de escena que en Unity se enlazaban en el inspector (`bye_mori`, `takePosition`, música al entrar, ruido del coche) están en `scripts/scenes/level.gd`, configurables desde el inspector del nodo raíz de cada escena.

## Cambios y aproximaciones
- **Shaders**: los Shader Graph no se pueden convertir; se han reescrito a mano por su intención (pixelado, viñeta y aberración cromática, contorno del coche, niebla, brillo de la luna y las farolas, contorno del sprite). Revisa colores e intensidades.
- **Luces**: la intensidad de URP no equivale a la de Godot; los valores son un punto de partida para ajustar a ojo.
- **SSAO** solo funciona con el renderizador Forward+ (el que usa el proyecto).
- **OptCamera** (cámara que dibujaba las opciones encima de todo) se sustituye por materiales sin prueba de profundidad.
- **Efecto VHS** (OnRenderImage) no funcionaba en URP, así que no se ha portado.
- **Coche**: en Unity había 3 submallas desactivadas que no se pueden identificar desde los datos; en Godot se ven todas. En CarStop la puerta que se abre se ha supuesto que es `door r` (cámbialo en `open_door` del nodo CarStop si no es esa).
- **Audio**: los WAV/MP3 de música se han pasado a OGG. El pitch negativo (audio al revés) usa copias invertidas en `assets/audio/music/reversed/`.
- **Fallos de Unity corregidos**: los botones de capítulo «2-IRA» y «3-NEGOCIACIÓN» no tenían método asignado y ahora cargan su diálogo; `<setBool:...>` (usado en Aceptación) se trata como `<Bool:...>`.
- La imagen de Mori del menú principal tenía alfa 1/255 en Unity (casi invisible) y se ha dejado igual.
- El estado (Bools y contenedores) dura la sesión, como en Unity en un build.
- La fuente es Liberation Sans (licencia OFL incluida), en lugar de la fuente por defecto de TextMeshPro.
- Solo se han copiado los assets que usan las escenas (no el pack de bosque ni las piezas de carretera sin usar). La escena TestScene no se ha portado.

## Rama Rig-tests (portada encima de lo anterior)
- **Mori en 3D**: `scenes/prefabs/mori.tscn` ahora tiene el modelo `assets/models/mori/rigged_claus.fbx` (nodo `Mori3D`) con `scripts/world/mori_controller.gd` (port de ClausController + FacePreset). Las poses del Animator (DEFAULT, SECOND, SIDE, HAPPY, DEPRESSED, FALL, STAND) se recortan de la única animación del FBX con los mismos fotogramas y velocidades. Parpadea sola, mueve la boca al hablar y las pupilas con `<e:N>`.
- **Cara**: `shaders/mori_face.gdshader` reescribe el FaceShader (cejas × ojos × boca y pupilas que giran con R_Rot/L_Rot). Las caras están en `FACE_PRESETS` de `mori_controller.gd`.
- **Comandos nuevos del diálogo**: `<c:pose>` (índice o nombre; los nombres que no existen en el Animator, como `side_eye` o `stand` en minúscula, se ignoran como en Unity), `<f:cara>`, `<e:ojos>`, `<pitch:SoundPlayer/valor>`. Pausa extra tras «.» (0,2 s) y «,» (0,15 s); el pitido y la boca solo en el canal 0.
- **Idiomas**: los diálogos tienen `text` (español) y `text_en` (inglés). El idioma se guarda en `user://settings.cfg` (PlayerPrefs "Language" en Unity). Los textos de menús usan `scripts/ui/localized_text.gd`.
- **Menús**: nuevo diseño (Canvas de 800×600 escalado ×2,4), botones transparentes con texto blanco y botón SALIR (fundido y cerrar). El botón de empezar muestra «Empezar», que es lo que ponía el TextSeterByStringReference en Unity.
- **Audio**: sonidos nuevos `impact`, `paper` y `windRiser`. La música funciona como el AudioChannel: fundido de 0,5 s entre canciones y bucle simple (sin «reverb tail»).
- **Escenas**: luz extra en el coche (CarDrive), luz direccional y nuevas posiciones en CarStop, Mori de pie y más cerca en Void, fuente del texto de Void a 76. Mori-Move (takePosition) usa la nueva posición y el giro de 70°. El evento `mori` (caída) ya no hace nada: la caída va con `<c:FALL>`. El contenedor Parade empieza en Bargaining.
- **Coche**: el interior usa la malla de `Interior.fbx` (guardada como `assets/models/car_interior.res`) y hay dos asientos nuevos (`car_chair.res`, material de contorno). La superficie del coche pasa de negro a gris 0,366.
- **Suposiciones a revisar**: Unity no guarda el nombre de las submallas del FBX, así que he supuesto que la nariz es la malla blanca, que `interior` es el salpicadero y `interior_001` los asientos. Los faros de CarStop bajan de 56,83 a 1 en Unity; aquí bajan en la misma proporción (energía 0,088), puede que quieras subirlos. Void no tiene luces: uso una luz ambiente gris azulada (`environments/void.tres`) para imitar la del skybox de Unity.
- **No portado**: plantillas de Opera GX / WebGL, escenas Promotional y Test, Miranda, Card, los modelos hand/cube/personaje/Banana Man, MoriPreviewUtility (herramienta del editor) y la fuente VCR (no se usa). `scripts/world/mori_sprite.gd` ya no se usa y se ha borrado.

## Mori «Tinta» (modelo nuevo de AnimationStudio)
- Mori usa ahora el modelo `AnimationStudio/Modelos/Mori-v3-Tinta` (la versión Tinta más reciente), exportado a `assets/models/mori_tinta/mori_tinta.glb`. Las seis caras pintadas están en `assets/models/mori_tinta/caras/`.
- Para volver a exportarlo después de editarlo en Blender: `herramientas/exportar_mori_tinta.py` (las instrucciones están dentro del archivo). No modifica el .blend.
- Los materiales son sin luz, como en Blender (blanco y negro puros; el filtro de color de la cámara sigue tiñéndolos). Los contornos son los cascos invertidos de Blender.
- **Poses** (`<c:...>`): el modelo solo trae la animación «Giro y guiño», así que las poses están hechas girando los huesos en `scripts/world/mori_controller.gd` (constantes `SIT` y `POSES`). En el coche está sentada con el torso girado hacia el conductor; FALL la tumba hacia atrás; STAND (Void) de pie. Cambia los ángulos ahí o sustitúyelas por animaciones de Blender cuando las tengas.
- **Caras** (`<f:...>`): Neutral y Angry → Mirada; Happy, Confident e Insane → Sonrisa; Closed → Parpadeo; Shame → Izquierda. `<e:1>`/`<e:2>` miran a la izquierda/derecha. Al hablar alterna con la boca abierta (Sonrisa). Parpadea sola.
- **Tamaño**: escala 0,6 (≈1 m), para que la cara quede donde estaba la del modelo anterior en Void y quepa sentada en el coche.
- El modelo anterior (`assets/models/mori/`, `assets/sprites/face/`, `shaders/mori_face.gdshader`, `materials/mori/`) ya no se usa; puedes borrarlo.
