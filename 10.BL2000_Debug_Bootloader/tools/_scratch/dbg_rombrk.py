# -*- coding: utf-8 -*-
import emu
from unicorn import UC_HOOK_CODE
from unicorn.x86_const import *

rom = open(emu.ROM, 'rb').read()
b = emu.Board(rom)
b.use_tf = True
b.run(30000)
b.out.clear()
print('rom byte F000:0000 =', hex(b.uc.mem_read(0xF0000, 1)[0]))

trace = []
def hook(uc, addr, size, ud):
    o = addr - 0xF0000
    trace.append(hex(o) if o < 0x10000 else 'RAM:' + hex(addr))

b.uc.hook_add(UC_HOOK_CODE, hook)
b.feed(b'G F000:0000\r')
b.run(300000)
print(trace[-45:])
print('CS:IP', hex(b.uc.reg_read(UC_X86_REG_CS)), hex(b.uc.reg_read(UC_X86_REG_IP)))
