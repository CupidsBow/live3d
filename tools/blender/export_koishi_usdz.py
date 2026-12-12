import bpy, os

scene = bpy.context.scene
scene.frame_start = 1
scene.frame_end = 150
scene.render.fps = 30

def base_image(mat):
    if not mat.use_nodes:
        return None
    for node in mat.node_tree.nodes:
        if node.type == 'TEX_IMAGE' and node.image:
            name = node.image.name.lower()
            if name.startswith('t') and name.endswith('.bmp'):
                continue
            if name.startswith('s') and (name.endswith('.png') or name.endswith('.bmp')):
                continue
            return node.image
    return None

for mat in bpy.data.materials:
    img = base_image(mat)
    if img is None:
        continue
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial'); out.location = (300,0)
    bsdf = nt.nodes.new('ShaderNodeBsdfPrincipled'); bsdf.location = (0,0)
    bsdf.inputs['Roughness'].default_value = 0.65
    bsdf.inputs['Metallic'].default_value = 0.0
    tex = nt.nodes.new('ShaderNodeTexImage'); tex.location = (-350,0)
    tex.image = img
    nt.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    nt.links.new(tex.outputs['Alpha'], bsdf.inputs['Alpha'])
    nt.links.new(bsdf.outputs['BSDF'], out.inputs['Surface'])
    if hasattr(mat, 'blend_method'):
        mat.blend_method = 'HASHED'

bpy.ops.wm.save_as_mainfile(filepath=r"D:\live3d\work\koishi-usd.blend")

out = r"D:\live3d\work\Koishi.usdz"
bpy.ops.wm.usd_export(
    filepath=out,
    selected_objects_only=False,
    visible_objects_only=True,
    export_animation=True,
    export_armatures=True,
    only_deform_bones=False,
    export_shapekeys=True,
    export_meshes=True,
    export_materials=True,
    export_textures=True,
    export_textures_mode='NEW',
    usdz_downscale_size='KEEP',
    generate_preview_surface=True,
    convert_orientation=True,
    export_lights=False,
    export_cameras=False,
    allow_unicode=True,
)
print("USDZ_DONE", out)
