# -*- coding: utf-8 -*-
import emu, os
from unicorn import UC_HOOK_CODE
from unicorn.x86_const import *

HERE = os.path.dirname(os.path.abspath(__file__))
DEMO = os.path.join(HERE, '..', 'demo', 'demo_g.bin')
rom = open(emu.ROM, 'rb').read()
b = emu.Board(rom)
b.use_tf = True
b.run(30000)
b.uc.mem_write(0x2000, open(DEMO, 'rb').read())
b.out.clear()
b.feed('G =2000 2007\r')
b.run(200000)
print('after G:', b.text().replace('\r', '').replace('\n', ' ')[:80])
b.out.clear()

trace = []
def hook(uc, addr, size, ud):
    o = addr - 0xF0000
    trace.append(hex(o) if o < 0x10000 else hex(addr))

b.uc.hook_add(UC_HOOK_CODE, hook)
b.feed('P\r')
b.run(2000)
print('trace:', trace[:40])
print('out:', repr(b.text()[:200]))
