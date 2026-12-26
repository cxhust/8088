# -*- coding: utf-8 -*-
"""生成一份真实的调试会话实录(用于说明文档)"""
import emu

rom = open(emu.ROM, 'rb').read()
b = emu.Board(rom)
b.use_tf = True
b.run(40000)
b.out.clear()

log = []

def pump(steps=300000):
    b.out.clear()
    b.run(steps)
    t = b.text().replace('\r', '')
    log.append(t)
    print(t, end='')
    return t

def cmd(s):
    b.feed(s + '\r')
    return pump()

cmd('R')
b.feed('L\r'); pump()
b.feed(':10200000B90300B000FEC0E80400E2F990F490C308\r'); pump()
b.feed(':00000001FF\r'); pump(600000)
cmd('D 2000 10')
cmd('G 200A')
cmd('R')
cmd('T')
cmd('P =2007')
cmd('D 2000 6')

open(r'C:\Users\cxhus\Doubao\chats\2026-12-26\new-chat-2\BL2000_Debug_Bootloader\demo\session.txt',
     'w', encoding='utf-8').write(''.join(log))

