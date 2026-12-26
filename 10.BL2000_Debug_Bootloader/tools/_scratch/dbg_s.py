# -*- coding: utf-8 -*-
import emu
from unicorn import UC_HOOK_CODE
from unicorn.x86_const import *

rom = open(emu.ROM, 'rb').read()
b = emu.Board(rom)
b.run(20000)
b.feed('F 3000 3005 5A\r')
b.run(20000)

log = []
def hook(uc, addr, size, ud):
    o = addr - 0xF0000
    if 0x9A0 <= o <= 0x9E0:
        log.append((hex(o), uc.reg_read(UC_X86_REG_AX), uc.reg_read(UC_X86_REG_BX),
                    uc.reg_read(UC_X86_REG_DX), uc.reg_read(UC_X86_REG_CX)))

b.uc.hook_add(UC_HOOK_CODE, hook)
b.out = bytearray()
b.feed('S 3000 301F 5A 5A\r')
b.run(20000)
print(len(log))
for r in log[:40]:
    print(r)
print(repr(b.text()))
