# -*- coding: utf-8 -*-
"""BDM 监控程序回归测试: 逐条命令跑一遍, 打印实际输出"""
import os
import emu

HERE = os.path.dirname(os.path.abspath(__file__))
DEMO_BIN = os.path.join(HERE, '..', 'demo', 'demo_g.bin')
DEMO_HEX = os.path.join(HERE, '..', 'demo', 'demo_g.hex')
rom = open(emu.ROM, 'rb').read()


def run(script, count=600000, demo=True):
    b = emu.Board(rom)
    b.use_tf = True
    b.run(30000)
    if demo:
        b.uc.mem_write(0x2000, open(DEMO_BIN, 'rb').read())
    b.out.clear()
    b.feed(script)
    b.run(count)
    return b


def case(title, script, count=600000):
    print('=' * 70)
    print('### ' + title)
    print('=' * 70)
    print(run(script, count).text().replace('\r', ''))


if __name__ == '__main__':
    case('? 帮助', b'?\r')
    case('R 显示寄存器', b'R\r')
    case('R AX 1234 / R', b'R AX 1234\rR\r')
    case('D 2000 30', b'D 2000 30\r')
    case('E 写入 / 逐字节', b'E 3000 11 22 33\rD 3000 4\r')
    case('F 填充', b'F 3100 310F AA\rD 3100 10\r')
    case('M 搬移(重叠)', b'F 3200 320F 5A\rM 3200 3204 0C\rD 3200 10\r')
    case('S 搜索', b'F 3000 3005 5A\rS 3000 301F 5A 5A\r')
    case('H 和/差', b'H 1234 000F\r')
    case('I/O 端口', b'I 200\rO 200 55\rI 200\r')
    case('G 断点', b'G =2000 2007\r')
    case('T 单步', b'T =2000\rT\rT 3\r')
    case('P 越过 CALL', b'G =2000 2007\rP\r')
    case('B 二进制下载(定长)', b'B 4000 4\r\x01\x02\x03\x04\rD 4000 8\r')
    case('B 二进制下载(4x55 结束)',
         b'B 4100\r\x11\x22\x33\x55\x55\x55\x55\rD 4100 8\r')
    case('L Intel HEX', b'L\r' + open(DEMO_HEX, 'rb').read() + b'D 2000 10\r')
    case('V 硬件自检', b'V\r', 3000000)
