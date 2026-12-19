## Sprite de Mori: Sprite3D con las "caras" recortadas de las hojas de sprites de Unity.
## set_face() acepta un índice (0-3, hoja Mori_Def) o un nombre (stand, insane, side_eye, depressed).
class_name MoriSprite
extends Sprite3D

const DEF := preload("res://assets/sprites/Mori_Def.png")
const ALT := preload("res://assets/sprites/Mori_2.png")
## Rectángulos (en píxeles, origen arriba-izquierda) y pivotes de Unity (origen abajo-izquierda).
const FACES := {
	"0": {"tex": "def", "rect": Rect2(126, 157, 962, 1678), "pivot": Vector2(0.6745574, 0.3191645)},
	"1": {"tex": "def", "rect": Rect2(1103, 128, 1011, 2076), "pivot": Vector2(0.63695735, 0.45033178)},
	"2": {"tex": "def", "rect": Rect2(2172, 74, 1209, 2173), "pivot": Vector2(0.5828499, 0.4159437)},
	"3": {"tex": "def", "rect": Rect2(3517, 67, 1092, 2173), "pivot": Vector2(0.5809353, 0.42814538)},
	"insane": {"tex": "alt", "rect": Rect2(98, 153, 1080, 2168), "pivot": Vector2(0.6777913, 0.43719748)},
	"stand": {"tex": "alt", "rect": Rect2(1287, 19, 918, 2748), "pivot": Vector2(0.52662104, 0.5012705)},
	"side_eye": {"tex": "alt", "rect": Rect2(2263, 74, 1208, 2173), "pivot": Vector2(0.5578007, 0.41324273)},
	"depressed": {"tex": "alt", "rect": Rect2(3708, 107, 908, 1663), "pivot": Vector2(0.6576412, 0.2648757)},
}

@export var face := "0"

func _ready() -> void:
	region_enabled = true
	set_face(face)

func set_face(value: String) -> void:
	if not FACES.has(value):
		push_warning("Cara de Mori desconocida: %s" % value)
		return
	face = value
	var f: Dictionary = FACES[value]
	texture = DEF if f.tex == "def" else ALT
	region_rect = f.rect
	var size: Vector2 = f.rect.size
	var pivot: Vector2 = f.pivot
	offset = Vector2((0.5 - pivot.x) * size.x, (0.5 - pivot.y) * size.y)
	var mat := material_override as ShaderMaterial
	if mat:
		mat.set_shader_parameter("sprite_texture", texture)

## LookTowardsPlayer (en CarStop se añadía a Mori desde la escena): girar hacia el jugador en Y.
@export var look_at_player := false

func _process(_delta: float) -> void:
	if not look_at_player:
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var target := global_position - (player.global_position - global_position)
	target.y = global_position.y
	if target.distance_squared_to(global_position) > 0.000001:
		look_at(target, Vector3.UP)
