## Port de ClausController.cs + FacePreset: el Mori 3D con rig.
## - Poses (<c:...>): recorta la única animación del FBX en los mismos clips que Unity
##   (MORI_DEFAULT, MORI_SECOND...) y las reproduce como el Animator (velocidad 0.15, fundido 0.25 s).
## - Caras (<f:...>): cambia las texturas de ojos, cejas, boca y pupilas del material de la cara.
## - Ojos (<e:...>): mueve las pupilas en 0.5 s. Parpadea sola y mueve la boca al hablar.
class_name MoriController
extends Node3D

const TAKE := "Armature|ArmatureAction"
const FPS := 24.0
## Clips del FBX (fotograma inicial, final, bucle, velocidad del estado en el Animator).
const CLIPS := {
	"DEFAULT": [0, 9, true, 0.15],
	"SECOND": [20, 30, true, 0.15],
	"SIDE": [40, 50, true, 0.15],
	"HAPPY": [60, 70, true, 0.15],
	"DEPRESSED": [79, 89, true, 0.15],
	"FALL": [100, 110, false, 1.0],
	"STAND": [120, 129, true, 0.15],
}
## _triggerNames de Unity: el número de <c:N> es el índice del trigger.
const TRIGGERS := ["DEFAULT", "SECOND", "SIDE", "HAPPY", "DEPRESSED", "FALL", "STAND"]
const BLEND := 0.25

const TEX := "res://assets/sprites/face/"
const FACE_PRESETS := {
	"Angry": {"eyebrows": "eyebrows/Angry_eyebrows", "eyes": "eyes/Angry_Eyes", "closed_eyes": "eyes/Closed_eyes", "mouth": "mouths/Neutral_Mouth", "opened_mouth": "mouths/Mouth_Open", "pupils": "eyes/Small_pupils"},
	"Closed": {"eyebrows": "eyebrows/Neutral_eyebrows", "eyes": "eyes/Closed_eyes", "closed_eyes": "eyes/Closed_eyes", "mouth": "mouths/Neutral_Mouth", "opened_mouth": "mouths/Mouth_Open", "pupils": "eyes/Pupils"},
	"Confident": {"eyebrows": "eyebrows/Neutral_eyebrows", "eyes": "eyes/Angry_Eyes", "closed_eyes": "eyes/Closed_eyes", "mouth": "mouths/Smile", "opened_mouth": "mouths/Mouth_Open", "pupils": "eyes/Pupils"},
	"Happy": {"eyebrows": "eyebrows/Neutral_eyebrows", "eyes": "eyes/Neutral_eyes", "closed_eyes": "eyes/Closed_eyes", "mouth": "mouths/Smile", "opened_mouth": "mouths/Mouth_Open", "pupils": "eyes/Pupils"},
	"Insane": {"eyebrows": "eyebrows/Neutral_eyebrows", "eyes": "eyes/Crazy_eyes", "closed_eyes": "eyes/Crazy_eyes", "mouth": "mouths/Smile", "opened_mouth": "mouths/Mouth_Open", "pupils": "eyes/Small_pupils"},
	"Neutral": {"eyebrows": "eyebrows/Neutral_eyebrows", "eyes": "eyes/Neutral_eyes", "closed_eyes": "eyes/Closed_eyes", "mouth": "mouths/Neutral_Mouth", "opened_mouth": "mouths/Mouth_Open", "pupils": "eyes/Pupils"},
	"Shame": {"eyebrows": "eyebrows/Neutral_eyebrows", "eyes": "eyes/Angry_Eyes", "closed_eyes": "eyes/Closed_eyes", "mouth": "mouths/Neutral_Mouth", "opened_mouth": "mouths/Mouth_Open", "pupils": "eyes/Pupils"},
}
## _eyesPresets de Unity: (R_Rot, L_Rot).
const EYES_PRESETS := [Vector2(-0.48, 1.19), Vector2(-2.19, -3.37), Vector2(-1.46, 2.99)]

## Pose inicial (MoriAnimator empieza en DEFAULT; MoriStandOnly, usado en Void, en STAND).
@export var default_state := "DEFAULT"
@export var face_preset := "Happy"
@export var face_material: ShaderMaterial

var _anim: AnimationPlayer
var _preset: Dictionary
var _mouth_opened := false
var _iterations_to_change_mouth := 1
var _eyes_tween: Tween

func _ready() -> void:
	_anim = find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _anim:
		_build_clips()
		set_state(default_state, 0.0)
	set_current_face(face_preset)
	_blink_loop()

func _tex(path: String) -> Texture2D:
	return load(TEX + path + ".png") as Texture2D

## Recorta los clips de la toma única del FBX, muestreando a 24 fps como en Unity.
func _build_clips() -> void:
	if not _anim.has_animation(TAKE):
		push_warning("MoriController: no se encuentra la animación %s" % TAKE)
		return
	var src := _anim.get_animation(TAKE)
	var lib := AnimationLibrary.new()
	for clip_name in CLIPS:
		var c: Array = CLIPS[clip_name]
		var t0: float = c[0] / FPS
		var t1: float = c[1] / FPS
		var a := Animation.new()
		a.length = t1 - t0
		a.loop_mode = Animation.LOOP_LINEAR if c[2] else Animation.LOOP_NONE
		for tr in src.get_track_count():
			var type := src.track_get_type(tr)
			if type not in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D]:
				continue
			var nt := a.add_track(type)
			a.track_set_path(nt, src.track_get_path(tr))
			var frames := int(round((t1 - t0) * FPS))
			for f in frames + 1:
				var t := t0 + f / FPS
				match type:
					Animation.TYPE_POSITION_3D:
						a.position_track_insert_key(nt, t - t0, src.position_track_interpolate(tr, t))
					Animation.TYPE_ROTATION_3D:
						a.rotation_track_insert_key(nt, t - t0, src.rotation_track_interpolate(tr, t))
					Animation.TYPE_SCALE_3D:
						a.scale_track_insert_key(nt, t - t0, src.scale_track_interpolate(tr, t))
		lib.add_animation(clip_name, a)
	_anim.add_animation_library("mori", lib)

func set_state(state: String, blend: float = BLEND) -> void:
	if _anim == null or not CLIPS.has(state):
		return
	_anim.play("mori/" + state, blend, CLIPS[state][3])

## <c:N> o <c:NOMBRE>. Como en Unity, los nombres que no son triggers (stand, side_eye...) se ignoran.
func set_trigger(value: String) -> void:
	if value.is_valid_int():
		var i := value.to_int()
		if i >= 0 and i < TRIGGERS.size():
			set_state(TRIGGERS[i], 0.0 if TRIGGERS[i] == "STAND" else BLEND)
	elif value in TRIGGERS:
		set_state(value, 0.0 if value == "STAND" else BLEND)

## <f:Nombre> (FacePreset de Resources/FacePresets).
func set_current_face(preset_name: String) -> void:
	if not FACE_PRESETS.has(preset_name):
		push_warning("Cara de Mori desconocida: %s" % preset_name)
		return
	face_preset = preset_name
	_preset = FACE_PRESETS[preset_name]
	if face_material == null:
		return
	face_material.set_shader_parameter("eyes", _tex(_preset.eyes))
	face_material.set_shader_parameter("mouth", _tex(_preset.mouth))
	face_material.set_shader_parameter("eyebrows", _tex(_preset.eyebrows))
	face_material.set_shader_parameter("pupils", _tex(_preset.pupils))
	_mouth_opened = false

## <e:N>: mueve las pupilas al preset N en 0.5 s.
func move_eyes(index: int) -> void:
	if index < 0 or index >= EYES_PRESETS.size() or face_material == null:
		return
	var target: Vector2 = EYES_PRESETS[index]
	if _eyes_tween:
		_eyes_tween.kill()
	_eyes_tween = create_tween().set_parallel()
	_eyes_tween.tween_property(face_material, "shader_parameter/r_rot", target.x, 0.5)
	_eyes_tween.tween_property(face_material, "shader_parameter/l_rot", target.y, 0.5)

## Se llama por cada letra escrita en el canal 0: abre y cierra la boca cada dos letras.
func talk() -> void:
	_iterations_to_change_mouth -= 1
	if _iterations_to_change_mouth >= 0 or _preset.is_empty() or face_material == null:
		return
	_iterations_to_change_mouth = 1
	_mouth_opened = not _mouth_opened
	face_material.set_shader_parameter("mouth", _tex(_preset.opened_mouth if _mouth_opened else _preset.mouth))

func stop_talking() -> void:
	if _preset.is_empty() or face_material == null:
		return
	face_material.set_shader_parameter("mouth", _tex(_preset.mouth))
	_mouth_opened = false

## BlinkRoutine: cada 1-5 s parpadea 1 o 2 veces (0.1 s cerrado, 0.1 s abierto).
func _blink_loop() -> void:
	while is_inside_tree():
		await get_tree().create_timer(randf_range(1.0, 5.0), false).timeout
		if not is_inside_tree():
			return
		for i in randi_range(1, 2):
			if face_material == null or _preset.is_empty():
				break
			face_material.set_shader_parameter("eyes", _tex(_preset.closed_eyes))
			await get_tree().create_timer(0.1, false).timeout
			if not is_inside_tree():
				return
			face_material.set_shader_parameter("eyes", _tex(_preset.eyes))
			await get_tree().create_timer(0.1, false).timeout
			if not is_inside_tree():
				return
