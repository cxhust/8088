from unicorn import *
from unicorn.x86_const import *

# 验证 16 位模式下 CS 的段基址行为
uc = Uc(UC_ARCH_X86, UC_MODE_16)
uc.mem_map(0, 0x100000, UC_PROT_ALL)
uc.mem_write(0xF0000, bytes([0xB8, 0x34, 0x12, 0xF4]))   # MOV AX,1234 ; HLT
uc.reg_write(UC_X86_REG_CS, 0xF000)
uc.reg_write(UC_X86_REG_IP, 0)
uc.emu_start(0xF0000, 0, count=10)
print('AX=', hex(uc.reg_read(UC_X86_REG_AX)))
print('CS=', hex(uc.reg_read(UC_X86_REG_CS)), 'IP=', hex(uc.reg_read(UC_X86_REG_IP)))
# 再验证: 用 CS:IP 段内取指 + 数据段
uc2 = Uc(UC_ARCH_X86, UC_MODE_16)
uc2.mem_map(0, 0x100000, UC_PROT_ALL)
uc2.mem_write(0xF0100, bytes([0x8B, 0x06, 0x00, 0x00, 0xF4]))  # MOV AX,[0000]
uc2.mem_write(0x00000, bytes([0x78, 0x56]))
uc2.reg_write(UC_X86_REG_CS, 0xF000)
uc2.reg_write(UC_X86_REG_IP, 0x100)
uc2.reg_write(UC_X86_REG_DS, 0)
uc2.emu_start(0xF0100, 0, count=10)
print('AX2=', hex(uc2.reg_read(UC_X86_REG_AX)))
