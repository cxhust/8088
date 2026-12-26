import sys
from unicorn import *
from unicorn.x86_const import *

# 微型测试: 验证 IN/OUT 钩子参数 与 INT 钩子时 IP 的位置
code = bytes([
    0xE4, 0x10,              # IN  AL,10h
    0xB4, 0x00,              # MOV AH,0
    0xB0, 0x12,              # MOV AL,12h
    0xE6, 0x11,              # OUT 11h,AL
    0xCC,                    # INT 3
    0xB8, 0x78, 0x56,        # MOV AX,5678h
    0xF4                     # HLT
])

uc = Uc(UC_ARCH_X86, UC_MODE_16)
uc.mem_map(0, 0x10000)
uc.mem_write(0x100, code)

seen = []

def hook_in(uc, port, size, ud):
    seen.append(('IN', port, size))
    if size == 1:
        uc.reg_write(UC_X86_REG_AL, 0xAB)
    return True

def hook_out(uc, *args):
    seen.append(('OUT', args))
    return True

def hook_intr(uc, intno, ud):
    ip = uc.reg_read(UC_X86_REG_IP)
    cs = uc.reg_read(UC_X86_REG_CS)
    seen.append(('INT', intno, hex(cs*16+ip)))
    uc.reg_write(UC_X86_REG_EIP, 0x100 + 9)   # 跳过 int3, 继续
    return True

try:
    uc.hook_add(UC_HOOK_INSN, hook_in, None, 1, 0, UC_X86_INS_IN)
    uc.hook_add(UC_HOOK_INSN, hook_out, None, 1, 0, UC_X86_INS_OUT)
except Exception as e:
    print('insn hook err', e)
uc.hook_add(UC_HOOK_INTR, hook_intr)

uc.reg_write(UC_X86_REG_CS, 0)
uc.reg_write(UC_X86_REG_IP, 0x100)
uc.emu_start(0x100, 0x100 + len(code))
print(seen)
print('AX=', hex(uc.reg_read(UC_X86_REG_AX)))
