from unicorn import *
from unicorn.x86_const import *

uc = Uc(UC_ARCH_X86, UC_MODE_16)
uc.mem_map(0, 0x100000, UC_PROT_ALL)
prefix = bytes([0xBB, 0xAA, 0xBB])          # MOV BX,0BBAAh
uc.mem_write(0xF0000, prefix + bytes([0xCC]))
uc.mem_write(0xF0100, bytes([0xB8, 0x99, 0x99, 0xF4]))
# IVT[3] = F000:0100
uc.mem_write(0x0C, bytes([0x00, 0x01, 0x00, 0xF0]))
uc.reg_write(UC_X86_REG_CS, 0xF000)
uc.reg_write(UC_X86_REG_DS, 0)
uc.reg_write(UC_X86_REG_SS, 0)
uc.reg_write(UC_X86_REG_SP, 0x8000)

info = {}

def hook_intr(uc, intno, ud):
    cs = uc.reg_read(UC_X86_REG_CS)
    ip = uc.reg_read(UC_X86_REG_IP)
    info['cs'] = cs
    info['ip'] = ip
    sp = uc.reg_read(UC_X86_REG_SP)
    # 压栈
    fl = uc.reg_read(UC_X86_REG_EFLAGS) & 0xFFFF
    def pushw(v):
        nonlocal sp
        sp = (sp - 2) & 0xFFFF
        uc.mem_write(sp, bytes([v & 0xFF, (v >> 8) & 0xFF]))
    pushw(fl); pushw(cs); pushw(ip)
    uc.reg_write(UC_X86_REG_SP, sp)
    seg = uc.mem_read(0x0C + 2, 2)
    off = uc.mem_read(0x0C, 2)
    seg = seg[0] | (seg[1] << 8)
    off = off[0] | (off[1] << 8)
    uc.reg_write(UC_X86_REG_CS, seg)
    uc.reg_write(UC_X86_REG_EIP, off)
    return True

uc.hook_add(UC_HOOK_INTR, hook_intr)
try:
    uc.emu_start(0xF0000, 0, count=50)
except UcError as e:
    print('stop', e)
print('info', info)
print('AX=', hex(uc.reg_read(UC_X86_REG_AX)), 'BX=', hex(uc.reg_read(UC_X86_REG_BX)))
print('SP=', hex(uc.reg_read(UC_X86_REG_SP)))
print('stack', uc.mem_read(0x7FFA, 6).hex())

