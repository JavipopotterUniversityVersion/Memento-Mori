## Port de LineGuide.cs + SimpleLineRendererConector.cs: dibuja una línea entre un punto 3D
## (la boca de Mori) y la posición en pantalla del bocadillo. En Unity el objeto estaba
## desactivado en el prefab, así que aquí también empieza oculto (activa `always_visible` para verlo).
extends MeshInstance3D

@export var start: Node3D
@export var end_control: Control
@export var color := Color(0.43921572, 1, 0.08627451, 1)
## Distancia delante de la cámara a la que se proyecta el extremo de la pantalla.
@export var z_offset := 0.2
@export var always_visible := false

var line_enabled := false
var _mesh := ImmediateMesh.new()

func _ready() -> void:
	mesh = _mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.no_depth_test = true
	material_override = mat
	top_level = true
	global_transform = Transform3D.IDENTITY

func _process(_delta: float) -> void:
	_mesh.clear_surfaces()
	if not (always_visible and line_enabled) or start == null or end_control == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var canvas_size := end_control.get_viewport_rect().size
	var win := Vector2(get_viewport().get_visible_rect().size)
	var p := end_control.get_global_rect().position + Vector2(end_control.size.x, end_control.size.y)
	var screen := p / canvas_size * win
	var world_end := cam.project_position(screen, z_offset)
	_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	_mesh.surface_add_vertex(start.global_position)
	_mesh.surface_add_vertex(world_end)
	_mesh.surface_end()
