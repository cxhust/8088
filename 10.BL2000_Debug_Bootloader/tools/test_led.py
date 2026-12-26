# -*- coding: utf-8 -*-
"""在 Unicorn 8088 仿真环境里验证 LED 流水灯例程的实际输出序列

用法: python test_led.py            (三种模式各跑一遍)
"""
import os
import subprocess
import sys

from unicorn import UC_HOOK_CODE
from unicorn.x86_const import UC_X86_REG_CS, UC_X86_REG_IP

import emu

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DEMO = os.path.join(ROOT, 'demo')
NASM = (r'E:\产品\8088单板机\6.白板01f0_0100  BL2000 微机原理实验文件包 对外版'
        r'\1.NASM汇编例程\8088 demo code 20251124 cs_ip_01f0_0100\ex006_debug\nasm.exe')


def build(mode):
    out = os.path.join(DEMO, 'led_flow_m%d.bin' % mode)
    subprocess.run([NASM, '-f', 'bin', '-DMODE=%d' % mode,
                    'led_flow.asm', '-o', out, '-l', os.devnull],
                   cwd=DEMO, check=True)
    return out


def run(mode, count=3000000, maxsteps=10):
    binp = build(mode)
    code = open(binp, 'rb').read()
    rom = open(emu.ROM, 'rb').read()
    b = emu.Board(rom)
    b.use_tf = True
    b.run(40000)                      # 进命令提示符
    b.uc.mem_write(0x2000, code)      # 相当于 B 命令装载
    seq = []
    last = [None]

    def hook(uc, addr, size, ud):
        v = b.led
        if v != last[0]:
            last[0] = v
            if v is not None:
                seq.append(v)

    b.uc.hook_add(UC_HOOK_CODE, hook)
    b.uc.reg_write(UC_X86_REG_CS, 0)
    b.uc.reg_write(UC_X86_REG_IP, 0x2000)
    b.run(count)
    return code, seq[:maxsteps]


if __name__ == '__main__':
    for m in (1, 2, 3):
        code, seq = run(m)
        print('MODE=%d  镜像 %d 字节  端口 0000H 输出序列: %s'
              % (m, len(code), ' '.join('%02X' % v for v in seq)))
