# -*- coding: utf-8 -*-
"""验证: 用 R DS/ES/SS/SP + G =01F0:0100 复现原 bootloader 的跳转环境"""
import emu

rom = open(emu.ROM, 'rb').read()
b = emu.Board(rom)
b.use_tf = True
b.run(40000)
b.out.clear()


def pump(n=300000):
    b.out.clear()
    try:
        b.run(n)
    except Exception as e:
        print('EXC', e)
    t = b.text().replace('\r', '')
    print(t, end='')
    return t


def cmd(s):
    b.feed(s + '\r')
    return pump()


b.feed('L\r'); pump()
b.feed(':10200000B90300B000FEC0E80400E2F990F490C308\r'); pump()
b.feed(':00000001FF\r'); pump(600000)
cmd('R DS 01F0')
cmd('R ES 01F0')
cmd('R SS 01F0')
cmd('R SP 5FFF')
cmd('G =01F0:0100 01F0:010A')
cmd('T')
cmd('R')
