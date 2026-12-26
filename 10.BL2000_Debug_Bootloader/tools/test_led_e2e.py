# -*- coding: utf-8 -*-
"""端到端: 用 BDM 的 L 装载 led_flow.hex, G 运行流水灯, NMI 停机"""
import os
import emu

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
rom = open(emu.ROM, 'rb').read()
b = emu.Board(rom)
b.use_tf = True
b.run(40000)
b.out.clear()


def pump(n=400000):
    b.out.clear()
    b.run(n)
    t = b.text().replace('\r', '')
    print(t, end='')
    return t


b.feed('L\r'); pump()
for ln in open(os.path.join(ROOT, 'demo', 'led_flow.hex'), encoding='ascii'):
    b.feed(ln.strip() + '\r'); pump()
b.feed('D 2000 10\r'); pump()
b.feed('G =2000\r'); pump(1500000)
print('\n[运行中 LED 端口 = %02X]' % b.led)
b.fire_int(2)                      # 按 NMI
pump(200000)
