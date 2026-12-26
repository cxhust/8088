# -*- coding: utf-8 -*-
"""一次性修版: 正文左对齐、代码块去缩进、删掉多余的强制分页"""
import io
import re

p = r'C:\Users\cxhus\Doubao\chats\2026-12-26\new-chat-2\BL2000_Debug_Bootloader\tools\make_manual.py'
s = io.open(p, encoding='utf-8').read()

s = s.replace("""BODY = ParagraphStyle('b', parent=SS['Normal'], fontName='CN', fontSize=10, leading=16.5,
                      firstLineIndent=0, spaceAfter=5, alignment=TA_JUSTIFY)""",
              """BODY = ParagraphStyle('b', parent=SS['Normal'], fontName='CN', fontSize=10, leading=16.5,
                      firstLineIndent=0, spaceAfter=5, alignment=TA_LEFT)""")

s = s.replace("""CODE = ParagraphStyle('code', parent=SS['Code'], fontName='CN', fontSize=8.2, leading=12,
                      textColor=colors.HexColor('#1b1b1b'))""",
              """CODE = ParagraphStyle('code', parent=SS['Code'], fontName='CN', fontSize=8.2, leading=12,
                      textColor=colors.HexColor('#1b1b1b'),
                      leftIndent=0, rightIndent=0, firstLineIndent=0, spaceBefore=0, spaceAfter=0)""")

mark = '    S.append(PageBreak())\n'
parts = s.split(mark)
keep = {0, 2, 7, 8}
out = []
for i, seg in enumerate(parts):
    out.append(seg)
    if i < len(parts) - 1 and i in keep:
        out.append(mark)
s = ''.join(out)
print('PageBreak 保留 %d 处 (原 %d 处)' % (s.count(mark), len(parts) - 1))

io.open(p, 'w', encoding='utf-8', newline='\n').write(s)
