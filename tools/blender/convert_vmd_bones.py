#!/usr/bin/env python3
"""⚠️ 已废弃：不要使用！

之前误以为要把 VMD 骨骼名从「左/右前缀」转成「.L/.R 后缀」。
实际上 mmd_tools 导入 VMD 时会**自动做 MMD 标准骨骼名映射**（"右足"→"足.R"），
手动转换反而会破坏映射，导致四肢骨骼全部丢失。

正确做法：直接用原始 VMD 导入（见 export_koishi_animated_gltf.py）。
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
    out = bytearray(d[:50])
    off = 50
    bc = struct.unpack_from('<I', d, off)[0]
    out += struct.pack('<I', bc)
    off += 4
    for _ in range(bc):
        name = d[off:off + 15].decode('shift_jis', 'replace').rstrip('\x00')
        out += encode(convert(name))
        out += d[off + 15: off + 15 + 4 + 12 + 16 + 64]
        off += 15 + 4 + 12 + 16 + 64
    out += d[off:]
    open(dst, 'wb').write(bytes(out))
    print('（已废弃工具）转换完成，但建议直接用原始 VMD 导入，不要用本脚本')


if __name__ == '__main__':
    if len(sys.argv) != 3:
        print(__doc__)
        sys.exit(1)
    main(sys.argv[1], sys.argv[2])
