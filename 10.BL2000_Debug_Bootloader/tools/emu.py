# -*- coding: utf-8 -*-
"""在 Unicorn 上模拟 8088 单板机, 运行 bdm.bin, 自动化验证监控程序"""
import sys, os
from unicorn import *
from unicorn.x86_const import *

HERE = os.path.dirname(os.path.abspath(__file__))
ROM = os.path.join(HERE, '..', 'bdm.bin')

class Board:
    def __init__(self, rom_bytes):
        self.uc = Uc(UC_ARCH_X86, UC_MODE_16)
        self.uc.mem_map(0, 0xF0000, UC_PROT_ALL)
        self.uc.mem_map(0xF0000, 0x10000, UC_PROT_ALL)
        self.uc.mem_write(0xF0000, rom_bytes.ljust(0x10000, b'\xff'))
        self.uc.mem_protect(0xF0000, 0x10000, UC_PROT_READ | UC_PROT_EXEC)   # ROM 只读
        self.inbuf = bytearray()
        self.out = bytearray()
        self.dlab = 0
        self.dl = 0
        self.dh = 0
        self.lcr = 0
        self.io = {}
        self.led = None
        self.steps = 0
        self.tf_armed = False
        self.use_tf = False
        uc = self.uc
        uc.hook_add(UC_HOOK_INSN, self.h_in, None, 1, 0, UC_X86_INS_IN)
        uc.hook_add(UC_HOOK_INSN, self.h_out, None, 1, 0, UC_X86_INS_OUT)
        uc.hook_add(UC_HOOK_INTR, self.h_intr)
        uc.hook_add(UC_HOOK_CODE, self.h_code)
        uc.reg_write(UC_X86_REG_CS, 0xF000)
        uc.reg_write(UC_X86_REG_IP, 0)
        uc.reg_write(UC_X86_REG_DS, 0)
        uc.reg_write(UC_X86_REG_ES, 0)
        uc.reg_write(UC_X86_REG_SS, 0)
        uc.reg_write(UC_X86_REG_SP, 0x1FFE)

    # ---- I/O ----
    def h_in(self, uc, port, size, ud):
        p = port & 0xFFF
        if 0x100 <= p <= 0x107:
            r = p & 7
            if r == 0:
                v = self.dl if self.dlab else (self.inbuf.pop(0) if self.inbuf else 0)
            elif r == 1:
                v = self.dh if self.dlab else 0
            elif r == 2:
                v = 0xC1
            elif r == 3:
                v = self.lcr
            elif r == 4:
                v = 0x03
            elif r == 5:
                v = 0x60 | (0x01 if self.inbuf else 0)
            elif r == 6:
                v = 0xB0
            else:
                v = 0
            return v
        if 0x200 <= p <= 0x203:
            return self.io.get(p, 0xFF)
        return 0xFF

    def h_out(self, uc, port, size, value, ud):
        p = port & 0xFFF
        if 0x100 <= p <= 0x107:
            r = p & 7
            if r == 0:
                if self.dlab:
                    self.dl = value
                else:
                    self.out.append(value & 0xFF)
            elif r == 1:
                if self.dlab:
                    self.dh = value
            elif r == 3:
                self.lcr = value
                self.dlab = (value >> 7) & 1
            return True
        if 0x200 <= p <= 0x203:
            self.io[p] = value
            return True
        if p == 0x000:
            self.led = value
            self.io[0] = value
            return True
        return True

    def h_wr(self, uc, access, address, size, value, ud):
        # ROM 区(F0000-FFFFF)按硬件行为当作只读: 写入无效
        if 0xF0000 <= address <= 0xFFFFF:
            return False
        return True

    def h_intr(self, uc, intno, ud):
        cs = uc.reg_read(UC_X86_REG_CS)
        ip = uc.reg_read(UC_X86_REG_IP)
        sp = uc.reg_read(UC_X86_REG_SP)
        fl = uc.reg_read(UC_X86_REG_EFLAGS) & 0xFFFF
        ss = uc.reg_read(UC_X86_REG_SS)
        base = ss * 16
        def pushw(v):
            nonlocal sp
            sp = (sp - 2) & 0xFFFF
            uc.mem_write(base + sp, bytes([v & 0xFF, (v >> 8) & 0xFF]))
        pushw(fl)
        pushw(cs)
        pushw(ip)
        uc.reg_write(UC_X86_REG_SP, sp)
        # 硬件中断入口清 TF/IF
        fl &= ~0x0300
        uc.reg_write(UC_X86_REG_EFLAGS, (uc.reg_read(UC_X86_REG_EFLAGS) & 0xFFFF0000) | fl)
        off = uc.mem_read(intno * 4, 2)
        seg = uc.mem_read(intno * 4 + 2, 2)
        off = off[0] | (off[1] << 8)
        seg = seg[0] | (seg[1] << 8)
        uc.reg_write(UC_X86_REG_CS, seg)
        uc.reg_write(UC_X86_REG_EIP, off)
        self.tf_armed = False
        return True

    def h_code(self, uc, address, size, ud):
        if not self.use_tf:
            return
        if self.tf_armed:
            self.tf_armed = False
            self.fire_int(1)
            return
        if uc.reg_read(UC_X86_REG_EFLAGS) & 0x100:
            self.tf_armed = True

    def fire_int(self, intno):
        uc = self.uc
        cs = uc.reg_read(UC_X86_REG_CS)
        ip = uc.reg_read(UC_X86_REG_IP)   # 下一条指令
        sp = uc.reg_read(UC_X86_REG_SP)
        ss = uc.reg_read(UC_X86_REG_SS)
        fl = uc.reg_read(UC_X86_REG_EFLAGS) & 0xFFFF
        base = ss * 16
        def pushw(v):
            nonlocal sp
            sp = (sp - 2) & 0xFFFF
            uc.mem_write(base + sp, bytes([v & 0xFF, (v >> 8) & 0xFF]))
        pushw(fl)
        pushw(cs)
        pushw(ip)
        uc.reg_write(UC_X86_REG_SP, sp)
        off = uc.mem_read(intno * 4, 2)
        seg = uc.mem_read(intno * 4 + 2, 2)
        off = off[0] | (off[1] << 8)
        seg = seg[0] | (seg[1] << 8)
        uc.reg_write(UC_X86_REG_CS, seg)
        uc.reg_write(UC_X86_REG_EIP, off)
        uc.reg_write(UC_X86_REG_EFLAGS, (uc.reg_read(UC_X86_REG_EFLAGS) & 0xFFFF0000) | (fl & ~0x100))

    def run(self, count=400000):
        try:
            pc = self.uc.reg_read(UC_X86_REG_CS) * 16 + self.uc.reg_read(UC_X86_REG_IP)
            self.uc.emu_start(pc, 0, count=count)
        except UcError as e:
            self.out += ('\n<<EMU ERROR: %s>>\n' % e).encode()

    def text(self):
        try:
            return self.out.decode('gbk')
        except UnicodeDecodeError:
            return self.out.decode('gbk', 'replace')

    def feed(self, data):
        if isinstance(data, str):
            data = data.encode('utf-8')
        self.inbuf += data


def show(t):
    print(t.replace('\r', ''))


if __name__ == '__main__':
    rom = open(ROM, 'rb').read()
    b = Board(rom)
    b.run(20000)
    show(b.text())
