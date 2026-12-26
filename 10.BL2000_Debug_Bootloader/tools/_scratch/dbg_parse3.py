# -*- coding: utf-8 -*-
import emu
from unicorn import UC_HOOK_MEM_WRITE, UC_HOOK_CODE
from unicorn.x86_const import *

rom = open(emu.ROM, 'rb').read()
b = emu.Board(rom)
b.use_tf = True
b.run(30000)
b.out.clear()

def memhook(uc, access, address, size, value, ud):
    if 0x430 <= address <= 0x437:
        print('WRITE', hex(address), size, hex(value),
              'from', hex(uc.reg_read(UC_X86_REG_CS) * 16 + uc.reg_read(UC_X86_REG_IP)))

b.uc.hook_add(UC_HOOK_MEM_WRITE, memhook)
b.feed('G =2000 2007\r')
b.run(200000)
print(repr(b.text()[:60]))
print(b.uc.mem_read(0x420, 0x20).hex(' '))
