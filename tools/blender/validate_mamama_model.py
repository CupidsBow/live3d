import bpy

PMX = r"D:\live3d\work\mamama\『Tiny ΔcatΔ』2\miku.pmx"

bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete()
for c in list(bpy.data.meshes): bpy.data.meshes.remove(c)
for c in list(bpy.data.materials): bpy.data.materials.remove(c)
for c in list(bpy.data.armatures): bpy.data.armatures.remove(c)
for c in list(bpy.data.images): bpy.data.images.remove(c)

bpy.ops.mmd_tools.import_model(
    filepath=PMX, scale=1.0,
    types={"MESH", "ARMATURE", "PHYSICS", "MORPHS"})

objs = list(bpy.context.scene.objects)
arms = [o for o in objs if o.type == 'ARMATURE']
arm = max(arms, key=lambda o: len(o.data.bones))
bones = list(arm.data.bones)

print("=== 模型 ===", arm.name)
print("BONE_COUNT", len(bones))

# 标准 MMD 骨骼清单（用于判断是否能套标准 VMD 动作）
STANDARD = ['全ての親', 'センター', 'グルーブ', '腰', '上半身', '上半身2', '首', '頭',
            '左肩', '左腕', '左ひじ', '左手首', '右肩', '右腕', '右ひじ', '右手首',
            '左足', '左ひざ', '左足首', '右足', '右ひざ', '右足首',
            '左足ＩＫ', '右足ＩＫ', '左つま先ＩＫ', '右つま先ＩＫ']
bone_set = set(b.name for b in bones)
print("STANDARD_BONES")
for s in STANDARD:
    print(('  [有] ' if s in bone_set else '  [缺] ') + s)

# IK 骨骼
ik = [b.name for b in bones if 'ＩＫ' in b.name or 'IK' in b.name]
print("IK_BONES", len(ik), ik)

# 全部骨骼名（分类输出）
print("ALL_BONES")
for i, b in enumerate(bones):
    print(f'  {i:3d} {b.name}')

# 骨骼层级（亲骨骼）
print("HIERARCHY")
for b in bones:
    parent = b.parent.name if b.parent else '(root)'
    print(f'  {b.name}  <-  {parent}')

# morph
meshes = [o for o in objs if o.type == 'MESH' and len(o.data.vertices) > 500]
for m in meshes[:2]:
    sk = len(m.data.shape_keys.key_blocks) if m.data.shape_keys else 0
    print("MESH", m.name, "verts", len(m.data.vertices), "shapekeys", sk)

# 主 mesh 的包围盒（判断高度和朝向）
import mathutils
for o in objs:
    if o.type == 'MESH' and len(o.data.vertices) > 500:
        bb = [o.matrix_world @ mathutils.Vector(c) for c in o.bound_box]
        print("BBOX", round(min(v.x for v in bb),2), round(max(v.x for v in bb),2),
              round(min(v.y for v in bb),2), round(max(v.y for v in bb),2),
              round(min(v.z for v in bb),2), round(max(v.z for v in bb),2))
        break

print("DONE")
