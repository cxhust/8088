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

def st(cmd, n=200000):
    b.feed(cmd + '\r')
    b.run(n)
    print('>>>', cmd, '|', b.text().replace('\r', '').replace('\n', ' ')[:120])
    b.out.clear()

st('G =2000 2007')
print('mem 2005..200F:', b.uc.mem_read(0x2005, 0xC).hex(' '))
st('T')
trace = []
def hook(uc, addr, size, ud):
    trace.append(hex(addr))
b.uc.hook_add(UC_HOOK_CODE, hook)
b.feed('T\r')
b.run(2000)
b.uc.hook_remove  # noop
print('trace:', trace[:12])
print(b.text().replace('\r', '').replace('\n', ' ')[:120])
