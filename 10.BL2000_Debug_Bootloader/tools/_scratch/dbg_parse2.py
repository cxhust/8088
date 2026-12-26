# -*- coding: utf-8 -*-
import emu
from unicorn import UC_HOOK_CODE
from unicorn.x86_const import *

rom = open(emu.ROM, 'rb').read()
b = emu.Board(rom)
b.use_tf = True
b.run(30000)
b.out.clear()

def word(addr):
    d = b.uc.mem_read(addr, 2)
    return d[0] | (d[1] << 8)

def hook(uc, addr, size, ud):
    o = addr - 0xF0000
    if o in (0x512, 0x51A, 0x4FF):
        print(hex(o), 'BX=', hex(uc.reg_read(UC_X86_REG_BX)),
              'AX=', hex(uc.reg_read(UC_X86_REG_AX)),
              'ARGC=', word(0x432), 'EQFLAG=', b.uc.mem_read(0x433, 1)[0],
              'RUNIP=', hex(word(0x4F2)), 'RUNCS=', hex(word(0x4F0)),
              'ARGV0=', hex(word(0x434)), 'ARGV1=', hex(word(0x436)))

b.uc.hook_add(UC_HOOK_CODE, hook)
b.feed('G =2000 2007\r')
b.run(200000)
print(repr(b.text()[:60]))
