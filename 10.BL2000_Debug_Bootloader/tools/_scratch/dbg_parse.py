# -*- coding: utf-8 -*-
import emu
from unicorn import UC_HOOK_CODE
from unicorn.x86_const import *

rom = open(emu.ROM, 'rb').read()
b = emu.Board(rom)
b.use_tf = True
b.run(30000)
b.out.clear()

log = []
cur = {'cmd': None}

def hook(uc, addr, size, ud):
    o = addr - 0xF0000
    if 0x4C0 <= o <= 0x560:
        log.append((hex(o), uc.reg_read(UC_X86_REG_AX), uc.reg_read(UC_X86_REG_SI),
                    uc.reg_read(UC_X86_REG_EFLAGS) & 1))

b.uc.hook_add(UC_HOOK_CODE, hook)
b.feed('G =2000 2007\r')
b.run(200000)
print(len(log))
for r in log[:70]:
    print(r)
print(repr(b.text()[:100]))
