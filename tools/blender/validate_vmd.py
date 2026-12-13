import bpy, struct

VMD = r"D:\live3d\work\yoursmile.vmd"

# 先解析 VMD 的骨骼名集合
d = open(VMD, 'rb').read()
off = 50
bone_count = struct.unpack_from('<I', d, off)[0]; off += 4
vmd_bones = set()
for i in range(bone_count):
    name = d[off:off+15].decode('shift_jis', 'replace').rstrip('\x00')
    vmd_bones.add(name)
    off += 15 + 4 + 12 + 16 + 64
print('VMD 骨骼数(去重):', len(vmd_bones))

# 加载 koishi-dance.blend 里的 Koishi armature
arms = [o for o in bpy.context.scene.objects if o.type == 'ARMATURE']
if not arms:
    print('NO_ARMATURE'); raise SystemExit
arm = max(arms, key=lambda o: len(o.data.bones))
koishi_bones = set(b.name for b in arm.data.bones)
print('Koishi 骨骼数:', len(koishi_bones))

# 对比
matched = vmd_bones & koishi_bones
unmatched = vmd_bones - koishi_bones
print('匹配骨骼数:', len(matched))
print('VMD 有但 Koishi 没有的骨骼数:', len(unmatched))
print('未匹配骨骼(前20):', sorted(unmatched)[:20])

# 导入 VMD 到 armature
bpy.context.view_layer.objects.active = arm
for o in bpy.context.selected_objects: o.select_set(False)
arm.select_set(True)
try:
    bpy.ops.mmd_tools.import_vmd(filepath=VMD, scale=1.0, margin=0)
    print('IMPORT_VMD_OK')
except Exception as e:
    print('IMPORT_ERROR', repr(e)); raise

if arm.animation_data and arm.animation_data.action:
    a = arm.animation_data.action
    print('ACTION:', a.name, '帧范围', tuple(a.frame_range), 'fcurves', len(a.fcurves))
    paths = set(fc.data_path.split('"')[1] for fc in a.fcurves if '"' in fc.data_path)
    print('导入后实际驱动骨骼数:', len(paths))
print('DONE')
