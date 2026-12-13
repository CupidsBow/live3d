#!/usr/bin/env python3
"""把 VMD 的骨骼名从「左/右前缀」转成「.L/.R 后缀」，适配 Miy 式等 .L/.R 命名模型。

用法：
    python convert_vmd_bones.py 输入.vmd 输出.vmd

说明：
- 有些 MMD 动作用「右ひざ」「左つま先ＩＫ」这种左右前缀命名；
- Miy 式等模型用「ひざ.R」「つま先ＩＫ.L」这种后缀命名；
- 本脚本只改写骨骼名字段，其余数据（位置/旋转/插值/表情/相机等）原样保留。
"""
import struct
import sys


def convert(name: str) -> str:
    if name.startswith('右'):
        return name[1:] + '.R'
    if name.startswith('左'):
        return name[1:] + '.L'
    return name


def encode(name: str) -> bytes:
    b = name.encode('shift_jis', errors='replace')
    if len(b) > 15:
        b = b[:15]
    return b + b'\x00' * (15 - len(b))


def main(src: str, dst: str) -> None:
    d = open(src, 'rb').read()
    assert d[:30].rstrip(b'\x00') == b'Vocaloid Motion Data 0002', '不是有效的 VMD 文件'

    out = bytearray(d[:50])  # header + model name 不变
    off = 50
    bc = struct.unpack_from('<I', d, off)[0]
    out += struct.pack('<I', bc)
    off += 4

    converted = 0
    for _ in range(bc):
        name = d[off:off + 15].decode('shift_jis', 'replace').rstrip('\x00')
        new = convert(name)
        if new != name:
            converted += 1
        out += encode(new)
        out += d[off + 15: off + 15 + 4 + 12 + 16 + 64]
        off += 15 + 4 + 12 + 16 + 64

    out += d[off:]  # 表情/相机/IK/光照等原样保留

    open(dst, 'wb').write(bytes(out))
    print(f'转换完成：{converted} 个骨骼帧改名')
    print(f'大小一致：{len(out)} == {len(d)}')


if __name__ == '__main__':
    if len(sys.argv) != 3:
        print(__doc__)
        sys.exit(1)
    main(sys.argv[1], sys.argv[2])
