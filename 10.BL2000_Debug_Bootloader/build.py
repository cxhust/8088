# -*- coding: utf-8 -*-
"""BL2000 DEBUG MONITOR (BDM) 构建脚本

    1) bdm_utf8.asm (UTF-8 母本) -> bdm.asm (GBK, 供 NASM 汇编, 串口中文不乱码)
    2) bdm.asm -> bdm.bin (64KB ROM 镜像) + bdm.lst (汇编列表)

用法:  python build.py        或直接双击 make.bat
"""
import glob
import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))
NASM_CANDIDATES = [
    os.environ.get('NASM', ''),
    r'E:\产品\8088单板机\6.白板01f0_0100  BL2000 微机原理实验文件包 对外版'
    r'\1.NASM汇编例程\8088 demo code 20251124 cs_ip_01f0_0100\ex006_debug\nasm.exe',
]


def find_nasm():
    for c in NASM_CANDIDATES:
        if c and os.path.isfile(c):
            return c
    w = shutil.which('nasm')
    if w:
        return w
    for pat in (r'E:\产品\**\nasm.exe', r'C:\**\nasm.exe'):
        hits = glob.glob(pat, recursive=True)
        if hits:
            return hits[0]
    return None


def main():
    os.chdir(ROOT)

    # ---- 1. UTF-8 母本 -> GBK ----
    src = os.path.join(ROOT, 'bdm_utf8.asm')
    dst = os.path.join(ROOT, 'bdm.asm')
    with open(src, encoding='utf-8') as f:
        text = f.read()
    with open(dst, 'w', encoding='gbk', newline='\r\n') as f:
        f.write(text)
    print('[1/2] bdm_utf8.asm -> bdm.asm (GBK)  完成')

    # ---- 2. 汇编 ----
    nasm = find_nasm()
    if not nasm:
        print('[ERROR] 找不到 nasm.exe: 请把它加入 PATH, 或用 set NASM=<完整路径> 指定')
        return 1
    print('[2/2] %s -f bin bdm.asm -o bdm.bin -l bdm.lst' % nasm)
    r = subprocess.run([nasm, '-f', 'bin', 'bdm.asm', '-o', 'bdm.bin', '-l', 'bdm.lst'],
                       capture_output=True, text=True, encoding='gbk', errors='replace')
    if r.returncode != 0:
        print(r.stdout)
        print(r.stderr)
        print('[ERROR] 汇编失败')
        return 1

    size = os.path.getsize(os.path.join(ROOT, 'bdm.bin'))
    print('[OK] bdm.bin = %d 字节 (64KB ROM 镜像), bdm.lst 已更新' % size)
    return 0


if __name__ == '__main__':
    sys.exit(main())
