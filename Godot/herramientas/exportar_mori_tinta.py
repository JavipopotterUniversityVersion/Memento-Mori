# Exporta el modelo Tinta de Mori (AnimationStudio) a glTF para Godot.
# Uso (desde PowerShell, con el Blender portátil de AnimationStudio):
#   & "C:\Users\admin\Documents\AnimationStudio\Blender-portatil\blender.exe" -b --factory-startup --disable-autoexec `
#     "C:\Users\admin\Documents\AnimationStudio\Modelos\Mori-v3-Tinta\Mori-v3-Tinta.blend" `
#     -P herramientas\exportar_mori_tinta.py -- assets\models\mori_tinta\mori_tinta.glb
# No guarda cambios en el .blend: solo cambia los materiales en memoria antes de exportar.
# Las caras (datos\Mirada.png, Sonrisa.png...) se copian aparte a assets/models/mori_tinta/caras/.
import bpy, sys
out = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "mori_tinta.glb"
# Los materiales de Blender son Emission (sin luz). Con Background, el exportador los marca
# como "unlit" (KHR_materials_unlit) y Godot los importa sin sombreado.
for m in bpy.data.materials:
    if not m.name.startswith("Mori") or not m.node_tree:
        continue
    nt = m.node_tree
    em = next((n for n in nt.nodes if n.bl_idname == 'ShaderNodeEmission'), None)
    out_node = next((n for n in nt.nodes if n.bl_idname == 'ShaderNodeOutputMaterial'), None)
    if em is None or out_node is None:
        continue
    bg = nt.nodes.new('ShaderNodeBackground')
    src = em.inputs['Color'].links[0].from_socket if em.inputs['Color'].is_linked else None
    if m.name == "Mori • Cara" and "Image Texture" in nt.nodes:
        src = nt.nodes["Image Texture"].outputs["Color"]  # cara base (Mirada); Godot cambia la textura
    if src:
        nt.links.new(src, bg.inputs['Color'])
    else:
        bg.inputs['Color'].default_value = em.inputs['Color'].default_value
    nt.links.new(bg.outputs[0], out_node.inputs['Surface'])
bpy.context.scene.frame_set(1)
for o in bpy.data.objects:
    o.select_set(False)
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
arm.select_set(True)
for o in bpy.data.collections['02   |   Personaje'].objects:
    o.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', use_selection=True, export_apply=True,
    export_animations=True, export_animation_mode='ACTIONS', export_force_sampling=True,
    export_cameras=False, export_lights=False, export_yup=True)
print("Exportado", out)
