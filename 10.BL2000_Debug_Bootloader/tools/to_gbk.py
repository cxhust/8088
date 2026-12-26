# -*- coding: utf-8 -*-
"""bdm_utf8.asm (UTF-8, 便于现代编辑器维护) -> bdm.asm (GBK, 供 NASM 汇编)

ROM 里的中文提示必须是 GBK, 否则 sscom 等 GBK 终端显示乱码。
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
src = os.path.join(ROOT, 'bdm_utf8.asm')
dst = os.path.join(ROOT, 'bdm.asm')

with open(src, encoding='utf-8') as f:
    text = f.read()

with open(dst, 'w', encoding='gbk', newline='\r\n') as f:
    f.write(text)

print('GBK 源码已生成: %s (%d 字节 UTF-8 字符)' % (dst, len(text)))
