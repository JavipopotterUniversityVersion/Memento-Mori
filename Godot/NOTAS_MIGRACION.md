# Memento Mori: migración de Unity a Godot

Proyecto Godot 4 (creado y probado con Godot 4.5.1; abre también en 4.7/4.8). Escena principal: `scenes/main_menu.tscn`.

## Cómo abrirlo
1. Abre Godot, pulsa **Importar** y elige `project.godot` de esta carpeta.
2. La primera vez Godot importa los modelos, el audio y las texturas (tarda unos segundos).
3. F5 para jugar.

Controles (igual que en Unity): ratón para mirar, clic izquierdo para elegir opción, Esc pausa, T libera el cursor, Tab acelera el texto, R reinicia el diálogo.

## Qué hay en cada sitio
| Unity | Godot |
|---|---|
| Escenas MainMenu, CarDrive, CarStop, Void | `scenes/main_menu.tscn`, `car_drive.tscn`, `car_stop.tscn`, `void.tscn` |
| Prefabs (Player, Mori, _opt, Car-Player, Moon, Highway Join Road) | `scenes/prefabs/` |
| ---DIALOGUE--- | `scenes/systems/dialogue.tscn` + `scripts/dialogue/` |
| Menu (pausa) / MainMenuCanvas | `scenes/ui/pause_menu.tscn` / `scenes/main_menu.tscn` |
| ---AUDIO--- (SoundPlayers) y SimpleAudioManager | Autoloads `AudioPerformer` y `MusicManager` |
| StringContainers y Bools (ScriptableObjects) | Autoload `GameState` |
| SceneLoader + UnFadeOnEnable | Autoload `SceneLoader` (un único fundido global) |
| PixelMat (pase full-screen de URP) + Volume | Autoload `PostFX` (shader de pantalla) + `environments/world.tres` |
| Resources/Dialogues/*.txt | `data/dialogues/*.tres` (mismo texto y mismos comandos `<cmd:arg>`) |

Los eventos de escena que en Unity se enlazaban en el inspector (`bye_mori`, `mori`, `takePosition`, música al entrar, ruido del coche) están en `scripts/scenes/level.gd`, configurables desde el inspector del nodo raíz de cada escena.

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
