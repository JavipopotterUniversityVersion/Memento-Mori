## Mori "Tinta" (AnimationStudio/Modelos/Mori-v3-Tinta), con la misma interfaz que tenía el
## ClausController del modelo anterior, para que los diálogos sigan funcionando igual:
## - Poses (<c:...>): el modelo nuevo solo trae la animación "Giro y guiño", así que las poses
##   (DEFAULT, SECOND, SIDE, HAPPY, DEPRESSED, FALL, STAND) se construyen aquí girando los
##   huesos (Torso, Cabeza, Hombros, Codos, Piernas, Botas). Ajusta los ángulos en POSES.
## - Caras (<f:...>): la cara es una textura pintada; cada FacePreset antiguo usa la más
##   parecida de las seis del modelo (Mirada, Sonrisa, Parpadeo, Guiño, Izquierda, Derecha).
## - Ojos (<e:N>): 0 al frente, 1 a la izquierda, 2 a la derecha.
## - Parpadea sola y, al hablar, alterna la cara con la boca abierta (Sonrisa).
class_name MoriController
extends Node3D

const TEX := "res://assets/models/mori_tinta/caras/"
const FACES := ["mirada", "sonrisa", "parpadeo", "guino", "izquierda", "derecha"]

## FacePresets del modelo anterior -> cara pintada del modelo Tinta.
const FACE_PRESETS := {
	"Neutral": "mirada",
	"Happy": "sonrisa",
	"Confident": "sonrisa",
	"Insane": "sonrisa",
	"Closed": "parpadeo",
	"Angry": "mirada",
	"Shame": "izquierda",
	"Wink": "guino",
}
## <e:N>: mirada al frente, a la izquierda o a la derecha.
const EYES := ["", "izquierda", "derecha"]

## _triggerNames de Unity: el número de <c:N> es el índice.
const TRIGGERS := ["DEFAULT", "SECOND", "SIDE", "HAPPY", "DEPRESSED", "FALL", "STAND"]
const BLEND := 0.25

## Poses: grados por hueso como Vector3(cabeceo, giro, inclinación) en el espacio del hueso
## (X = adelante/atrás, Z = girar a los lados, Y = ladear). "sit" = sentada (en el coche).
## Sentada en el asiento del copiloto, con el torso y la cabeza girados hacia el conductor
## (en el modelo anterior la pose sentada ya miraba al jugador).
const SIT := {"Pierna I": Vector3(-85, 0, 0), "Pierna D": Vector3(-85, 0, 0), "Bota I": Vector3(85, 0, 0), "Bota D": Vector3(85, 0, 0),
	"Torso": Vector3(0, 45, 0), "Cabeza": Vector3(0, 25, 0)}
const POSES := {
	"DEFAULT": {"sit": true, "bones": {}},
	"SECOND": {"sit": true, "bones": {"Cabeza": Vector3(0, 12, 8), "Torso": Vector3(0, 6, 0)}},
	"SIDE": {"sit": true, "bones": {"Cabeza": Vector3(0, 30, 0), "Torso": Vector3(0, 10, 0)}},
	"HAPPY": {"sit": true, "bones": {"Cabeza": Vector3(-8, 0, -10)}},
	"DEPRESSED": {"sit": true, "bones": {"Cabeza": Vector3(25, 0, 0), "Torso": Vector3(10, 0, 0), "Hombro I": Vector3(0, 0, 6), "Hombro D": Vector3(0, 0, -6)}},
	"FALL": {"sit": true, "bones": {"Cabeza": Vector3(-20, 0, 0)}, "fall": true},
	"STAND": {"sit": false, "bones": {}},
}
## Balanceo suave de reposo (grados de la cabeza) y su periodo.
const SWAY := 1.5
const SWAY_TIME := 4.0

## Pose inicial: DEFAULT (sentada en el coche). En Void se pone STAND.
@export var default_state := "DEFAULT"
@export var face_preset := "Happy"

var _skeleton: Skeleton3D
var _anim: AnimationPlayer
var _face_mat: StandardMaterial3D
var _textures := {}
var _base_face := "sonrisa"
var _gaze := ""
var _blinking := false
var _mouth_opened := false
var _iterations_to_change_mouth := 1
var _state := ""
var _fall_tween: Tween
var _rest_basis: Basis

func _ready() -> void:
	_rest_basis = transform.basis
	for f in FACES:
		_textures[f] = load(TEX + f + ".png")
	_skeleton = find_child("Skeleton3D", true, false) as Skeleton3D
	var face := find_child("Rostro", true, false) as MeshInstance3D
	if face and face.mesh:
		var src := face.mesh.surface_get_material(0) as StandardMaterial3D
		if src:
			_face_mat = src.duplicate()
			face.set_surface_override_material(0, _face_mat)
	if _skeleton:
		_build_poses()
		set_state(default_state, 0.0)
	set_current_face(face_preset)
	_blink_loop()

func _bone_path(bone: String) -> NodePath:
	return NodePath(str(get_path_to(_skeleton)) + ":" + bone)

func _bone_rot(bone: String, deg: Vector3) -> Quaternion:
	var i := _skeleton.find_bone(bone)
	var rest := _skeleton.get_bone_rest(i).basis.get_rotation_quaternion()
	# Los huesos de este rig apuntan hacia delante: su Z local es "arriba".
	var delta := Quaternion(Basis(Vector3.RIGHT, deg_to_rad(deg.x)) * Basis(Vector3.BACK, deg_to_rad(deg.y)) * Basis(Vector3.UP, deg_to_rad(deg.z)))
	return rest * delta

func _build_poses() -> void:
	_anim = AnimationPlayer.new()
	_anim.name = "MoriPoses"
	add_child(_anim)
	_anim.root_node = NodePath("..")
	var lib := AnimationLibrary.new()
	var all_bones := ["Torso", "Cabeza", "Hombro I", "Hombro D", "Codo I", "Codo D", "Pierna I", "Pierna D", "Bota I", "Bota D"]
	for pose_name in POSES:
		var p: Dictionary = POSES[pose_name]
		var a := Animation.new()
		a.length = SWAY_TIME
		a.loop_mode = Animation.LOOP_LINEAR
		for bone in all_bones:
			if _skeleton.find_bone(bone) < 0:
				continue
			var deg: Vector3 = p.bones.get(bone, Vector3.ZERO)
			if p.sit and SIT.has(bone):
				deg += SIT[bone]
			var t := a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(t, _bone_path(bone))
			if bone == "Cabeza":
				a.rotation_track_insert_key(t, 0.0, _bone_rot(bone, deg))
				a.rotation_track_insert_key(t, SWAY_TIME * 0.5, _bone_rot(bone, deg + Vector3(SWAY, 0, SWAY)))
				a.rotation_track_insert_key(t, SWAY_TIME, _bone_rot(bone, deg))
			else:
				a.rotation_track_insert_key(t, 0.0, _bone_rot(bone, deg))
		lib.add_animation(pose_name, a)
	_anim.add_animation_library("mori", lib)

func set_state(state: String, blend: float = BLEND) -> void:
	if _anim == null or not POSES.has(state):
		return
	_state = state
	_anim.play("mori/" + state, blend)
	if _fall_tween:
		_fall_tween.kill()
	if POSES[state].get("fall", false):
		# Caída hacia atrás girando sobre los pies (sustituye al clip FALL del modelo anterior).
		_fall_tween = create_tween()
		_fall_tween.tween_property(self, "basis", _rest_basis * Basis(Vector3.RIGHT, deg_to_rad(-80)), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		transform.basis = _rest_basis

## <c:N> o <c:NOMBRE>. Como en Unity, los nombres que no son triggers (stand, side_eye...) se ignoran.
func set_trigger(value: String) -> void:
	if value.is_valid_int():
		var i := value.to_int()
		if i >= 0 and i < TRIGGERS.size():
			set_state(TRIGGERS[i], 0.0 if TRIGGERS[i] == "STAND" else BLEND)
	elif value in TRIGGERS:
		set_state(value, 0.0 if value == "STAND" else BLEND)

## <f:Nombre>: cara pintada equivalente al FacePreset antiguo.
func set_current_face(preset_name: String) -> void:
	if not FACE_PRESETS.has(preset_name):
		push_warning("Cara de Mori desconocida: %s" % preset_name)
		return
	face_preset = preset_name
	_base_face = FACE_PRESETS[preset_name]
	_mouth_opened = false
	_refresh_face()

## <e:N>: 0 al frente, 1 izquierda, 2 derecha.
func move_eyes(index: int) -> void:
	if index < 0 or index >= EYES.size():
		return
	_gaze = EYES[index]
	_refresh_face()

## Se llama por cada letra escrita en el canal 0: abre y cierra la boca cada dos letras.
func talk() -> void:
	_iterations_to_change_mouth -= 1
	if _iterations_to_change_mouth >= 0:
		return
	_iterations_to_change_mouth = 1
	_mouth_opened = not _mouth_opened
	_refresh_face()

func stop_talking() -> void:
	_mouth_opened = false
	_refresh_face()

func _refresh_face() -> void:
	if _face_mat == null:
		return
	var face := _base_face
	if _blinking:
		face = "parpadeo"
	elif _mouth_opened:
		face = "sonrisa" if _base_face != "sonrisa" else "mirada"
	elif _gaze != "" and _base_face == "mirada":
		face = _gaze
	_face_mat.albedo_texture = _textures[face]

## Parpadeo: cada 1-5 s parpadea 1 o 2 veces (0.1 s cerrado, 0.1 s abierto), como en Unity.
func _blink_loop() -> void:
	while is_inside_tree():
		await get_tree().create_timer(randf_range(1.0, 5.0), false).timeout
		if not is_inside_tree():
			return
		for i in randi_range(1, 2):
			if _base_face == "parpadeo":
				break
			_blinking = true
			_refresh_face()
			await get_tree().create_timer(0.1, false).timeout
			if not is_inside_tree():
				return
			_blinking = false
			_refresh_face()
			await get_tree().create_timer(0.1, false).timeout
			if not is_inside_tree():
				return
