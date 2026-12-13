import bpy, struct

VMD = r"D:\live3d\work\yoursmile_converted.vmd"
d = open(VMD, 'rb').read()
off = 50
bc = struct.unpack_from('<I', d, off)[0]; off += 4
vmd_bones = set()
for i in range(bc):
    name = d[off:off+15].decode('shift_jis', 'replace').rstrip('\x00')
    vmd_bones.add(name)
    off += 15 + 4 + 12 + 16 + 64
print('转换后 VMD 骨骼数:', len(vmd_bones))

arms = [o for o in bpy.context.scene.objects if o.type == 'ARMATURE']
arm = max(arms, key=lambda o: len(o.data.bones))
koishi_bones = set(b.name for b in arm.data.bones)
print('Koishi 骨骼数:', len(koishi_bones))

matched = vmd_bones & koishi_bones
print('严格匹配骨骼数:', len(matched), '/', len(vmd_bones))
print('匹配率: %.1f%%' % (len(matched)/len(vmd_bones)*100))

# 关键部位匹配检查
for key in ['上半身', '下半身', 'ひざ.R', 'ひじ.R', 'つま先ＩＫ.R', '首', '頭', 'センター', '腕.R', '手首.R', '中指１.R']:
    print(f'  {key}: {"✅" if key in matched else "❌ 无"}')

bpy.context.view_layer.objects.active = arm
for o in bpy.context.selected_objects: o.select_set(False)
arm.select_set(True)
bpy.ops.mmd_tools.import_vmd(filepath=VMD, scale=1.0, margin=0)
if arm.animation_data and arm.animation_data.action:
    a = arm.animation_data.action
    paths = set(fc.data_path.split('"')[1] for fc in a.fcurves if '"' in fc.data_path)
    print('导入后实际驱动骨骼数:', len(paths))
print('DONE')
