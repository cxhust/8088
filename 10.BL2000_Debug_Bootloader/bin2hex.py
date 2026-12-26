# -*- coding: utf-8 -*-
"""
bin2hex.py --- 把二进制文件转成 Intel HEX(供 BDM 监控程序的 L 命令使用)

用法:
    python bin2hex.py 输入.bin [输出.hex] [起始地址]

说明:
    - 每条数据记录 16 字节, 记录类型 00
    - 文件尾为 :00000001FF
    - 起始地址默认 0; 若你的 .bin 是用 org 2000h 汇编的, 请写 2000
      (Intel HEX 里的地址就是 CPU 的段内偏移)
"""
import sys


def bin2hex(data, base=0, reclen=16):
    lines = []
    for off in range(0, len(data), reclen):
        chunk = data[off:off + reclen]
        addr = (base + off) & 0xFFFF
        rec = [len(chunk), (addr >> 8) & 0xFF, addr & 0xFF, 0x00] + list(chunk)
        chk = (-sum(rec)) & 0xFF
        lines.append(':' + ''.join('%02X' % b for b in rec + [chk]))
    lines.append(':00000001FF')
    return '\r\n'.join(lines) + '\r\n'


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return 1
    src = sys.argv[1]
    dst = sys.argv[2] if len(sys.argv) > 2 else src.rsplit('.', 1)[0] + '.hex'
    base = int(sys.argv[3], 16) if len(sys.argv) > 3 else 0
    with open(src, 'rb') as f:
        data = f.read()
    text = bin2hex(data, base)
    with open(dst, 'w', newline='', encoding='ascii') as f:
        f.write(text)
    print('%s -> %s  (%d 字节, 起始 %04XH, %d 条记录)'
          % (src, dst, len(data), base, text.count(':')))
    return 0


if __name__ == '__main__':
    sys.exit(main())
