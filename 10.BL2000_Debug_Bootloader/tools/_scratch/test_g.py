# -*- coding: utf-8 -*-
"""验证 G / T / P 命令"""
import emu, os

HERE = os.path.dirname(os.path.abspath(__file__))
DEMO = os.path.join(HERE, '..', 'demo', 'demo_g.bin')

def newboard():
    rom = open(emu.ROM, 'rb').read()
    b = emu.Board(rom)
    b.use_tf = True                     # 打开 TF 单步模拟
    b.run(30000)
    b.uc.mem_write(0x2000, open(DEMO, 'rb').read())
    b.out.clear()
    return b

def step(b, cmd, n=200000):
    b.feed(cmd + '\r')
    b.run(n)
    print('>>> ' + cmd)
    print(b.text().replace('\r', ''))
    b.out.clear()

b = newboard()
step(b, 'G =2000 2007')      # 运行到 2007 (call) 断点
step(b, 'T')                 # 单步进入 call
step(b, 'T 2')               # 连续单步 2 条
step(b, 'P')                 # 越过当前指令
