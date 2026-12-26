# -*- coding: utf-8 -*-
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu

rom = open(emu.ROM, 'rb').read()

def run(script, count=1500000):
    b = emu.Board(rom)
    b.run(30000)
    b.out.clear()
    b.feed(script)
    b.run(count)
    return b

def show(t):
    print(t.replace('\r', ''))

def case(title, script):
    print('=' * 70)
    print('### ' + title)
    print('=' * 70)
    b = run(script)
    show(b.text())

if __name__ == '__main__':
    case('R 显示寄存器', 'R\r')
    case('R AX 1234 + R', 'R AX 1234\rR\r')
    case('D 2000 20', 'D 2000 20\r')
    case('E 2000 11 22 33 / D 2000 4', 'E 2000 11 22 33\rD 2000 4\r')
    case('F 3000 300F AA / D 3000 10', 'F 3000 300F AA\rD 3000 10\r')
    case('M 3000 3100 10 / D 3100 10', 'F 3000 300F C3\rM 3000 3100 10\rD 3100 10\r')
    case('S 3000 301F C3 C3', 'F 3000 3005 5A\rS 3000 301F 5A 5A\r')
    case('H 1234 000F', 'H 1234 000F\r')
    case('I/O', 'I 200\rO 200 55\rI 200\r')
    case('B 下载4字节', b'B 4000 4\r' + bytes([1, 2, 3, 4]) + b'D 4000 8\r')
