# -*- coding: utf-8 -*-
"""验证 NMI 停机 / ROM 断点保护 / E 逐字节 / R SP / D 续显"""
import emu, os

HERE = os.path.dirname(os.path.abspath(__file__))
DEMO = os.path.join(HERE, '..', 'demo', 'demo_g.bin')
rom = open(emu.ROM, 'rb').read()


def board(demo=True):
    b = emu.Board(rom)
    b.use_tf = True
    b.run(30000)
    if demo:
        b.uc.mem_write(0x2000, open(DEMO, 'rb').read())
    b.out.clear()
    return b


def show(b, tag):
    print('### ' + tag)
    print(b.text().replace('\r', ''))
    b.out.clear()


# 1. 死循环程序 + NMI 停机
b = board(False)
b.uc.mem_write(0x2000, bytes([0xEB, 0xFE]))          # jmp $
b.feed('G =2000\r')
b.run(20000)
print('### G 死循环中(尚未 NMI):', repr(b.text()[-40:]))
b.out.clear()
b.fire_int(2)                                        # 模拟按 NMI 键
b.run(20000)
show(b, 'NMI 停机')

# 2. 在 ROM 里下断点 → 应提示不可写
b = board(False)
b.feed('G F000:0000\r')
b.run(20000)
show(b, 'ROM 中断点保护')

# 3. E 逐字节修改
b = board(False)
b.feed('E 3000\r12 34 .\r')                          # 12 -> 34, '.' 结束
b.run(200000)
show(b, 'E 逐字节')
b.feed('D 3000 4\r')
b.run(200000)
show(b, 'D 查看')

# 4. R SP 修改 + D 续显
b = board(False)
b.feed('R SP 7000\rR\r')
b.run(200000)
show(b, 'R SP 7000')
b.feed('D 2000 10\rD\r')
b.run(200000)
show(b, 'D 续显')
