import bpy
for m in bpy.data.materials:
    if not m.use_nodes:
        continue
    bsdf = next((n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'), None)
    alpha = bsdf.inputs['Alpha'].default_value if bsdf else None
    base = tuple(round(x, 3) for x in bsdf.inputs['Base Color'].default_value[:3]) if bsdf else None
    texs = [n.image.name for n in m.node_tree.nodes if n.type == 'TEX_IMAGE' and n.image]
    print("MAT", repr(m.name), "alpha", alpha, "base", base, "blend", getattr(m, 'blend_method', None), "tex", texs)
print("IMAGES", [(i.name, i.filepath, bool(i.packed_file)) for i in bpy.data.images])
