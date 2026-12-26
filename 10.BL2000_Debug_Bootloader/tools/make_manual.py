# -*- coding: utf-8 -*-
"""生成《BL2000 调试监控程序 (BDM) 使用说明》PDF"""
import os
from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER, TA_JUSTIFY, TA_LEFT
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import (BaseDocTemplate, Frame, KeepTogether, PageBreak,
                               PageTemplate, Paragraph, Spacer, Table, TableStyle,
                               XPreformatted)

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, 'BL2000_调试监控程序使用说明_V1.0.pdf')
SESSION = os.path.join(ROOT, 'demo', 'session.txt')

pdfmetrics.registerFont(TTFont('CN', r'C:\Windows\Fonts\simsun.ttc', subfontIndex=0))
pdfmetrics.registerFont(TTFont('CNB', r'C:\Windows\Fonts\simhei.ttf'))
# 新宋体(NSimSun)为等宽字体: ASCII 半角、汉字全角, 用于终端录像与代码块, 保证列对齐
pdfmetrics.registerFont(TTFont('CNM', r'C:\Windows\Fonts\simsun.ttc', subfontIndex=1))

SS = getSampleStyleSheet()
TITLE = ParagraphStyle('t', parent=SS['Title'], fontName='CNB', fontSize=26, leading=34,
                       spaceAfter=6, alignment=TA_CENTER)
SUB = ParagraphStyle('s', parent=SS['Normal'], fontName='CN', fontSize=13, leading=22,
                     alignment=TA_CENTER, textColor=colors.HexColor('#333333'))
H1 = ParagraphStyle('h1', parent=SS['Heading1'], fontName='CNB', fontSize=16, leading=24,
                    spaceBefore=14, spaceAfter=8, textColor=colors.HexColor('#10396b'))
H2 = ParagraphStyle('h2', parent=SS['Heading2'], fontName='CNB', fontSize=12.5, leading=20,
                    spaceBefore=10, spaceAfter=5, textColor=colors.HexColor('#1a4b85'))
BODY = ParagraphStyle('b', parent=SS['Normal'], fontName='CN', fontSize=10, leading=16.5,
                      firstLineIndent=0, spaceAfter=5, alignment=TA_LEFT, wordWrap='CJK')
BULLET = ParagraphStyle('ul', parent=BODY, leftIndent=12, bulletIndent=3, spaceAfter=3)
NOTE = ParagraphStyle('note', parent=BODY, fontSize=9.5, leading=15,
                      textColor=colors.HexColor('#8a4b00'))
CODE = ParagraphStyle('code', parent=SS['Code'], fontName='CNM', fontSize=8.2, leading=12,
                      textColor=colors.HexColor('#1b1b1b'),
                      leftIndent=0, rightIndent=0, firstLineIndent=0, spaceBefore=0, spaceAfter=0)
CAP = ParagraphStyle('cap', parent=BODY, fontName='CN', fontSize=9, leading=14,
                     alignment=TA_CENTER, textColor=colors.HexColor('#555555'))
TCELL = ParagraphStyle('tc', parent=BODY, fontName='CN', fontSize=8.6, leading=13,
                       alignment=TA_LEFT, spaceAfter=0, wordWrap='CJK')
THEAD = ParagraphStyle('th', parent=TCELL, fontName='CNB', textColor=colors.white)


def P(txt, st=BODY):
    return Paragraph(txt, st)


def bullets(items):
    return [Paragraph(t, BULLET, bulletText='•') for t in items]


def code(txt, width=None):
    """等宽/中文混排的代码块, 带浅灰底"""
    t = Table([[XPreformatted(txt, CODE)]], colWidths=[width or 170 * mm])
    t.setStyle(TableStyle([
        ('BACKGROUND', (0, 0), (-1, -1), colors.HexColor('#f4f5f7')),
        ('BOX', (0, 0), (-1, -1), 0.4, colors.HexColor('#c8ccd4')),
        ('LEFTPADDING', (0, 0), (-1, -1), 6),
        ('RIGHTPADDING', (0, 0), (-1, -1), 6),
        ('TOPPADDING', (0, 0), (-1, -1), 5),
        ('BOTTOMPADDING', (0, 0), (-1, -1), 5),
    ]))
    return t


def table(head, rows, widths, align='LEFT'):
    data = [[Paragraph(h, THEAD) for h in head]]
    for r in rows:
        data.append([Paragraph(str(c), TCELL) for c in r])
    t = Table(data, colWidths=widths, repeatRows=1)
    t.hAlign = 'LEFT'
    t.setStyle(TableStyle([
        ('BACKGROUND', (0, 0), (-1, 0), colors.HexColor('#1a4b85')),
        ('ROWBACKGROUNDS', (0, 1), (-1, -1), [colors.white, colors.HexColor('#f2f4f8')]),
        ('GRID', (0, 0), (-1, -1), 0.35, colors.HexColor('#aab2c0')),
        ('VALIGN', (0, 0), (-1, -1), 'MIDDLE'),
        ('LEFTPADDING', (0, 0), (-1, -1), 4),
        ('RIGHTPADDING', (0, 0), (-1, -1), 4),
        ('TOPPADDING', (0, 0), (-1, -1), 3),
        ('BOTTOMPADDING', (0, 0), (-1, -1), 3),
    ]))
    return t


def footer(canvas, doc):
    canvas.saveState()
    canvas.setFont('CN', 8)
    canvas.setFillColor(colors.HexColor('#777777'))
    canvas.drawString(18 * mm, 12 * mm, 'BL2000 调试监控程序 (BDM) V1.0 使用说明')
    canvas.drawRightString(A4[0] - 18 * mm, 12 * mm, '第 %d 页' % doc.page)
    canvas.setStrokeColor(colors.HexColor('#cccccc'))
    canvas.line(18 * mm, 15.5 * mm, A4[0] - 18 * mm, 15.5 * mm)
    canvas.restoreState()


def build():
    doc = BaseDocTemplate(OUT, pagesize=A4,
                          leftMargin=20 * mm, rightMargin=20 * mm,
                          topMargin=18 * mm, bottomMargin=20 * mm,
                          title='BL2000 调试监控程序 (BDM) 使用说明 V1.0',
                          author='BL2000 8088 单板机')
    frame = Frame(doc.leftMargin, doc.bottomMargin, doc.width, doc.height, id='f')
    doc.addPageTemplates([PageTemplate(id='p', frames=[frame], onPage=footer)])
    S = []

    # ------------------------------------------------------------------ 封面
    S.append(Spacer(1, 30 * mm))
    S.append(P('BL2000 8088 单板机', SUB))
    S.append(P('调试监控程序 BDM', TITLE))
    S.append(Spacer(1, 4 * mm))
    S.append(P('使用说明书', ParagraphStyle('x', parent=SUB, fontSize=17, fontName='CNB')))
    S.append(Spacer(1, 2 * mm))
    S.append(P('版本 V1.0　　2026-12-26', SUB))
    S.append(Spacer(1, 18 * mm))
    S.append(table(['项目', '内容'], [
        ['程序名称', 'BDM (BL2000 Debug Monitor) V1.0'],
        ['程序性质', 'ROM 驻留 Bootloader + 调试监控程序（对标 DOS DEBUG 的常用功能）'],
        ['适用硬件', 'BL2000 8088 单板机：8088 CPU / 32KB RAM / 64KB ROM / PC16550 串口'],
        ['镜像尺寸', '65525 字节（64KB ROM 的全部内容；代码 0x0000-0x154A，其余填 0xFF，0xFFF0 处复位远跳转）'],
        ['通信参数', '9600 bps，8 数据位，无校验，1 停止位（18.432MHz，分频 120）'],
        ['源码规模', '2073 行 NASM 源码（含中文注释），GBK 编码，可直接汇编'],
    ], [32 * mm, 138 * mm]))
    S.append(Spacer(1, 14 * mm))
    S.append(P('交付文件清单', H2))
    S.append(table(['文件', '说明'], [
        ['bdm_utf8.asm', '源码母本（UTF-8，便于 VSCode 等编辑器阅读与修改）'],
        ['bdm.asm', '由母本转出的 GBK 源码，供 NASM 汇编（串口中文提示不乱码）'],
        ['bdm.bin', '64KB ROM 镜像，直接用编程器烧写'],
        ['bdm.lst', 'NASM 汇编列表，可查任意地址对应的指令'],
        ['build.py / make.bat', '一键构建：母本转 GBK + 调用 NASM 生成 bdm.bin'],
        ['bin2hex.py', '二进制文件转 Intel HEX（供 L 命令使用）'],
        ['demo/', '演示程序（org 2000h）+ HEX 文件 + 调试会话实录'],
        ['tools/emu.py 等', '基于 Unicorn 的 8088 仿真验证环境（可选，用于无板卡时验证）'],
        ['本 PDF', '使用说明书'],
    ], [38 * mm, 132 * mm]))

    S.append(PageBreak())

    # ------------------------------------------------------------------ 1
    S.append(P('1　概述', H1))
    S.append(P('BDM 是在原 <font face="CNB">boot2022.asm</font> 基础上重写的 ROM 驻留程序。它保留了“串口下载并跳转执行”的 Bootloader 本性，'
               '又把一个完整的调试监控程序塞进了同一片 ROM：上电后进入 <font face="CNB">BDM&gt;</font> 命令提示符，'
               '可以下载程序、检查与修改内存、查看与修改寄存器、设断点、单步、读写 I/O 端口，并用 NMI 键随时把跑飞的程序停下来。'
               '全部功能只用 8086 指令实现，不依赖任何外部工具和上位机软件，一块板子 + 一个串口助手即可完成从下载到调试的全过程。'))

    S.append(P('1.1　功能一览', H2))
    S.append(table(['功能类别', '命令', '说明'], [
        ['帮助', '?', '打印命令表'],
        ['寄存器', 'R / R 寄存器 值', '显示 12 个寄存器与 8 个标志位；单条查看/修改'],
        ['内存查看', 'D [地址 [长度]]', '十六进制 + ASCII 双列显示，支持续显'],
        ['内存修改', 'E 地址 [字节..]', '批量写入或逐字节交互修改（可回退、跳过）'],
        ['块操作', 'F / M / S', '填充、搬移（自动处理重叠）、搜索（最多 4 字节模式）'],
        ['运算', 'H 值1 值2', '十六进制和与差'],
        ['运行控制', 'G / T / P', '连续运行（最多 4 断点）、单步 n 步、单步越过 CALL/INT'],
        ['程序装载', 'B / L', '原始二进制（定长或 4×55H 结束）、Intel HEX 文件'],
        ['I/O', 'I 端口 / O 端口 值', '读/写任意 I/O 端口'],
        ['自检', 'V', 'LED 流水灯 + 8255 数码管显示，用于确认板卡基本可用'],
        ['紧急停机', 'NMI 按键', '运行中按板上的 NMI 键，立即停机并显示现场'],
    ], [24 * mm, 40 * mm, 106 * mm]))

    S.append(P('1.2　与原 boot2022.asm 的对比', H2))
    S.append(table(['对比项', 'boot2022.asm（原版）', 'BDM V1.0（本程序）'], [
        ['上电表现', '打印 www.i8088.cn，LED 闪 3 次，8255 显示，然后静默等串口', '打印横幅，直接进入 BDM&gt; 命令提示符'],
        ['接收数据', '只能收原始字节流，收到 55H 触发跳转', 'B 命令：定长或 4×55H 结束；L 命令：Intel HEX'],
        ['下载后行为', '立刻跳到 01F0:0100 执行，无从干预', '停在提示符，可用 D 检查、R 改寄存器后再 G 运行'],
        ['寄存器', '不可见', 'R 查看/修改全部 12 个寄存器'],
        ['内存', '不可见', 'D/E/F/M/S 查看、修改、填充、搬移、搜索'],
        ['断点/单步', '无', '最多 4 个断点；T n 单步；P 越过子程序'],
        ['中止运行程序', '只能按复位（现场全丢）', '按 NMI 键，停机并保留现场，可继续单步'],
        ['端口', '无', 'I/O 命令直接读写'],
        ['代码规模', '786 行 / 约 5.4KB', '2073 行 / 5451 字节'],
        ['复位向量', '0xFFF0: EA 00 00 00 F0', '同（完全一致）'],
    ], [26 * mm, 72 * mm, 72 * mm]))

    S.append(P('1.3　与老工程（01F0 段）的兼容', H2))
    S.append(P('原版下载完直接把<font face="CNB">DS=SS=01F0、SP=5FFF、CS:IP=01F0:0100</font>交给用户程序，'
               '而 BDM 的缺省现场是<font face="CNB">DS=ES=SS=0000、SP=7FFE、CS:IP=0000:2000</font>；两者物理地址同为 0x2000，'
               '但段内偏移不同。若你的程序是按 01F0 段编址的（例如工程目录名 cs_ip_01f0_0100 下的例程），运行前用 5 条命令把环境还原：'))
    S.append(code('R DS 01F0        ; 数据段\n'
                  'R ES 01F0        ; 附加段\n'
                  'R SS 01F0        ; 堆栈段\n'
                  'R SP 5FFF        ; 栈顶 = 01F0:5FFF = 物理 7FFF\n'
                  'G =01F0:0100 01F0:010A      ; 从 01F0:0100 运行, 断点设在 01F0:010A'))


    # ------------------------------------------------------------------ 2
    S.append(P('2　硬件环境与存储布局', H1))
    S.append(P('2.1　I/O 端口（板上 74LS138 译码）', H2))
    S.append(table(['端口', '器件/用途', '说明'], [
        ['0000H', '8 只 LED', '写 1 点亮；板上 0800H 为同一组寄存器的别名'],
        ['0100H-0107H', 'PC16550 串口', 'RBR/THR、IER、FCR、LCR、MCR、LSR；板上 01F0H-01F7H 为别名'],
        ['0200H-0203H', '8255', 'A 口数码管段码、B 口位选、C 口按键输入、0203H 控制字'],
        ['0300H-0303H', '8253', '计数器 0-2 与控制字（BDM 未使用，留给用户）'],
    ], [30 * mm, 34 * mm, 106 * mm]))

    S.append(P('2.2　存储器与占用', H2))
    S.append(table(['地址范围', '容量', '用途', '用户程序可否使用'], [
        ['00000H-003FFH', '1KB', '中断向量表（256 项）', '可用，但 INT1/INT2/INT3 已被 BDM 接管'],
        ['00400H-005FFH', '512B', 'BDM 变量区（见附录 C）', '禁止占用'],
        ['00600H-01FFEH', '6.5KB', 'BDM 监控栈（栈顶 1FFE）', '禁止占用'],
        ['02000H-07FFFH', '24KB', '用户程序区（默认装载地址 2000H）', '程序与数据都放这里'],
        ['08000H-0FFFFH', '32KB', '无器件，读回 FFH', '不要使用'],
        ['F0000H-FFFFFH', '64KB', 'ROM：BDM 程序本体', '只读'],
    ], [34 * mm, 16 * mm, 62 * mm, 58 * mm]))
    S.append(P('注：BDM 只能按 16 位线性地址（0000H-FFFFH）访问内存，因此 ROM 区（F0000H 以上）无法用 D/E/G 命令直接读写，'
               '原因见 5.6 节。ROM 内容请查 bdm.lst。', NOTE))

    S.append(P('2.3　中断向量占用', H2))
    S.append(table(['向量', '用途', 'BDM 的用法'], [
        ['INT 1 (0004H)', '单步异常', 'TF=1 时每条指令后进入，用作单步停机点'],
        ['INT 2 (0008H)', 'NMI', '板上 NMI 按键，用作紧急停机'],
        ['INT 3 (000CH)', '断点指令 0CCH', '断点实现，命中后回到监控'],
    ], [30 * mm, 26 * mm, 114 * mm]))
    S.append(P('这三个向量在复位时被改写到 F000 段，用户程序不要重新设置，否则断点、单步、NMI 停机全部失效。', NOTE))

    S.append(PageBreak())

    # ------------------------------------------------------------------ 3
    S.append(P('3　上电、下载与运行', H1))
    S.append(P('3.1　上电时序', H2))
    S.append(code('复位 → CPU 从 FFFF0H 取 EA 00 00 00 F0 → 跳到 F000:0000\n'
                  '     → CLI/CD、DS=ES=SS=0000、SP=1FFE\n'
                  '     → 变量初始化（现场缺省 CS:IP=0000:2000、SP=7FFE、FLAGS=0202H）\n'
                  '     → 串口初始化（9600 8N1）\n'
                  '     → 安装 INT1 / INT2 / INT3 向量\n'
                  '     → 打印横幅 → 提示符 BDM>'))
    S.append(P('3.2　串口终端设置', H2))
    S.append(P('使用板上自带的 CH340 虚拟串口（见“5.USB驱动CH340”目录），任意串口助手均可。建议设置：'))
    S.extend(bullets([
        '9600 bps / 8 数据位 / 无校验 / 1 停止位 / 无流控；',
        '接收区用“文本模式”，编码选 GBK（否则中文提示乱码）；',
        '发送 HEX 文件或二进制时，字符间隔/行间隔设 10-50ms（PC16550 的 FIFO 在 8088 轮询下承受不了满速连发）；',
        '发送 Intel HEX 时关掉“自动加回车换行”，由文件自带 CRLF。',
    ]))

    S.append(P('3.3　下载二进制程序（B 命令）', H2))
    S.append(P('与老流程只差“先敲一个 B”：'))
    S.append(code('BDM>B                     ; 缺省装到 2000H，以连续 4 个 55H 结束\n'
                  'BDM>B 3000                ; 装到 3000H\n'
                  'BDM>B 2000 0120           ; 装到 2000H，固定收 0x120 = 288 字节'))
    S.append(P('发出命令后 BDM 打印“等待接收二进制数据...”，此时在串口助手里发送 .bin 文件；'
               '若用 4×55H 结束方式，需在文件末尾追加 55 55 55 55（BDM 不把这 4 个字节计入长度）。'
               '接收结束后打印“接收 xxxx 字节, 起始地址 xxxx”，随后可用 D 检查、G 运行。'))

    S.append(P('3.4　下载 Intel HEX（L 命令）', H2))
    S.append(P('L 命令按记录解析，支持 00（数据）、01（结束）记录，其它类型（02/03/04/05）跳过不报错，'
               '因此可以直接发 Keil / NASM / objcopy 产生的 HEX。没有 HEX 文件时用随附脚本转换：'))
    S.append(code('python bin2hex.py demo\\demo_g.bin demo\\demo_g.hex 2000\n'
                  '   → 每行 16 字节，末行 :00000001FF，起始地址 2000H'))
    S.append(P('装载完成后打印“装载完成, 地址范围 2000-200F”，说明覆盖范围；中途按 ESC 可中止。'))


    # ------------------------------------------------------------------ 4
    S.append(P('4　命令参考', H1))
    S.append(P('命令不区分大小写，参数之间用空格分隔，回车执行。地址可写成 <font face="CNB">2000</font>（缺省段 0000）'
               '或 <font face="CNB">01F0:0100</font> 两种形式，一律按 16 位线性地址处理。'))

    cmds = [
        ('4.1　?　显示命令表',
         '?',
         '打印全部命令的一行说明。任何时候输入 ? 都不会影响内存和寄存器。',
         None),
        ('4.2　R　显示/修改寄存器',
         'R\nR AX\nR AX 1234',
         '不带参数显示 12 个寄存器（AX BX CX DX SP BP SI DI DS ES CS IP）和 8 个标志位（OF DF IF TF SF ZF AF PF CF）。'
         '带两个字符的寄存器名显示单个寄存器；再跟一个值则立即赋值。注意回显的是<font face="CNB">修改前</font>的旧值，'
         '赋完值可用 R 复核。SS 与 SP 用 R SS / R SP 设置（它们决定运行用户程序时的栈）。',
         'R AX 1234\nAX=0000\nBDM>R\nAX=1234  BX=0000  ...'),
        ('4.3　D　显示内存',
         'D\nD 2000\nD 2000 40\nD 01F0:0100 20',
         '每行 16 字节：地址、16 个十六进制字节、右侧 ASCII（不可见字符显示为点）。长度以字节计，缺省 128 字节。'
         '只给 D 不带参数时，从上次显示结束处继续（续显）。',
         'D 2000 10\n2000: B9 03 00 B0 00 FE C0 E8  04 00 E2 F9 90 F4 90 C3 |................|'),
        ('4.4　E　修改内存',
         'E 3000 11 22 33\nE 3000',
         '后面跟字节则连续写入；只给地址则进入逐字节交互：显示当前字节并等待输入——输入两位十六进制即写入并前进一字节，'
         '空格跳过（不修改）前进，减号回退一字节，句点或回车结束。',
         'E 3000\n3000 00. 12\n3001 00. 34\n3002 00. .'),
        ('4.5　F　填充',
         'F 起始 结束 值',
         '用单字节值填满含首尾的区间。例：F 3000 30FF 00 把 256 字节清零。',
         None),
        ('4.6　M　搬移',
         'M 源 目的 长度',
         '块搬移，长度以字节计。源与目的重叠时自动判方向（正向/反向拷贝），不会破坏数据。',
         'M 2000 2010 20'),
        ('4.7　S　搜索',
         'S 起始 结束 值..\nS 2000 20FF 55 AA',
         '在区间内搜索 1-4 个字节的模式，打印全部匹配地址（每行一个）。找不到时不打印。',
         'S 3000 3004 11  →  3000 3003'),
        ('4.8　H　十六进制和/差',
         'H 值1 值2',
         '打印两个 16 位数之和与差（FFFFH 回绕），常用于算块长度：H 30FF 3000 得到长度 0100。',
         'H 1234 000F\n1243 1225'),
        ('4.9　G　运行',
         'G\nG 2007\nG =2000 2007 2010\nG =01F0:0100 01F0:010A',
         '先按 =地址 设定起点（可写段:偏移），再把后面每个地址设成断点（最多 4 个，必须落在 RAM），然后恢复现场运行。'
         '命中断点或按 NMI 后回到提示符并显示寄存器。断点在停机时自动撤除，内存恢复原值，下次 G 重新安装。',
         'G 200A\n** 停机 ** 断点\nAX=0001 ... IP=200A'),
        ('4.10　T　单步',
         'T\nT 3\nT =2000\nT =2000 5',
         '执行 n 条指令（缺省 1 条）后停机，每一步都显示寄存器。n 步是“连续走完 n 步再停”，中途按 NMI 可提前停。',
         'T\n** 停机 ** 单步  ... IP=2005'),
        ('4.11　P　单步越过子程序',
         'P\nP =2007',
         '若当前指令是 CALL NEAR(E8)、CALL FAR(9A) 或 INT n(CD)，就在其<font face="CNB">下一条指令</font>处埋一个临时断点并全速运行，'
         '从而一步跨过整个子程序；否则退化为普通单步。停机原因显示“单步(越过 CALL/INT)”。',
         'P =2007\n** 停机 ** 单步(越过 CALL/INT)  ... IP=200A'),
        ('4.12　B　接收二进制',
         'B\nB 3000\nB 2000 0120',
         '缺省装入 2000H；给长度则收满即停，不给长度则以连续 4 个 55H 作为结束标志。'
         '接收过程中不做任何校验，长度需自己保证（B 命令没有校验和，收错要重发）。',
         'B 4000 4\n接收 0004 字节, 起始地址 4000'),
        ('4.13　L　接收 Intel HEX',
         'L',
         '逐行解析 HEX 记录并写入内存，支持段地址记录（类型 02/04）为基址，遇到 01 记录结束，'
         '结尾打印装载覆盖范围。数据行有错时报“HEX 记录错误”并停止。',
         'L\n装载完成, 地址范围 2000-200F'),
        ('4.14　I / O　端口读写',
         'I 200\nO 200 FF',
         'I 读一个字节端口并显示；O 向端口写一个字节。端口号为 16 位十六进制（0000-FFFF）。'
         '例：O 0 FF 点亮全部 LED，I 201 读 8255 B 口。',
         'I 200\n0200: 5A'),
        ('4.15　V　硬件自检',
         'V',
         'LED 逐位流水点亮（D0-D7），随后在 8255 数码管上显示 “8088”，最后全灭清屏。'
         '若流水灯或数码管不对，先查 74LS138 译码与 8255 初始化，而不是怀疑程序。',
         'V\n硬件自检: LED 流水灯(D0-D7) + 8255 数码管显示  8088'),
        ('4.16　NMI 按键　紧急停机',
         '（板上 NMI 按钮）',
         '用户程序跑飞、死循环、或 Makefile 里忘了写出口时，按板上的 NMI 键即可停机，'
         '现场完整保留，可 R/D 检查、T 单步、G 继续（G 从当前 IP 继续）。这是 BDM 最实用的一条“命令”。',
         '** 停机 ** NMI 按键'),
    ]
    for title, syn, desc, ex in cmds:
        blk = [P(title, H2)]
        blk.append(P('语法：' + syn.replace('\n', '　|　'), ParagraphStyle(
            'syn', parent=BODY, fontName='CN', textColor=colors.HexColor('#0b3d91'), spaceAfter=3)))
        blk.append(P(desc))
        if ex:
            blk.append(code(ex))
        S.append(KeepTogether(blk))


    # ------------------------------------------------------------------ 5
    S.append(P('5　实现原理', H1))
    S.append(P('这一节说明“为什么能停下来、为什么能回去”，也是二次开发时必须遵守的约定。'))

    S.append(P('5.1　现场帧：24 字节的寄存器快照', H2))
    S.append(P('中断入口先按固定顺序压栈，形成 24 字节（12 字）的现场帧，从栈顶（低地址）向上依次是：'))
    S.append(KeepTogether(table(['偏移', '内容', '偏移', '内容'], [
        ['+0', 'ES', '+12', 'BX'],
        ['+2', 'DS', '+14', 'AX'],
        ['+4', 'BP', '+16', 'IP'],
        ['+6', 'DI', '+18', 'CS'],
        ['+8', 'SI', '+20', 'FLAGS'],
        ['+10', 'DX', '+22', '（原栈内容）'],
    ], [16 * mm, 40 * mm, 16 * mm, 40 * mm])))
    S.append(P('中断发生时 CPU 已经压入了 FLAGS/CS/IP，入口再压 AX-BX-CX-DX-SI-DI-BP-DS-ES 共 9 个字，'
               '于是整帧 24 字节。监控程序把这 24 字节复制到变量区 REGS（0000:0400 起），'
               '同时把中断前的 SS:SP 记到 IMG_SS/IMG_SP（SP 要回加 24）。所有命令看到的“寄存器”就是这张表，'
               '改寄存器就是改这张表。'))
    S.append(P('恢复现场走反向流程：把 REGS 写回栈上原位 → SS:SP 指回去 → 依次 POP ES…AX → IRET。'
               '因此 G/T/P 本质上都是“改完现场帧 → RESUME”。'))

    S.append(P('5.2　断点', H2))
    S.append(P('8088 没有硬件断点寄存器，BDM 用最经典的“改字节”法：'))
    S.extend(bullets([
        '设置：读出目标地址原字节存入 BRKOLD，写入 0CCH（INT 3）；写下后回读校验，失败（写不进，例如在 ROM 里）则撤除已设断点并报错。',
        '命中：CPU 执行到 0CCH 产生 INT 3，入口保存现场，此时栈上的 IP 已指向断点后的地址。',
        '确认：用 IP-1 查 BRKLIN 表，只有确认是自己埋的断点才把 IP 减 1，避免把用户程序自己写的 0CCH 误判。',
        '撤除：停机时统一把所有断点字节写回原值（UNBRK_ALL），保证 D/E 看到的内存与用户程序真实内容一致，也保证单步能走过去。',
        '重新装：下次 G 时按参数重新安装，断点表不跨命令保留。',
    ]))
    S.append(P('最多 4 个断点，且只能设在 RAM（0000-7FFF）内；断点地址必须是某条指令的首字节，否则会执行到指令中间导致乱序。', NOTE))

    S.append(P('5.3　单步', H2))
    S.append(P('把 FLAGS 的 TF 置 1 再 IRET，CPU 每执行完一条指令就产生 INT 1，入口即停机点。'
               'T n 的实现是停机后把 STEPCNT 减 1，非零则重新置 TF 继续单步，为零才回到提示符——'
               '所以 T 3 会连续打印三组寄存器。'))

    S.append(P('5.4　P（越过子程序）', H2))
    S.append(P('不靠 TF，而是“在返回地址上埋临时断点”：先读当前 IP 处的指令字节，'
               'E8 → 长度 3、9A → 长度 5、CD → 长度 2，在 IP+长度 处写 0CCH，然后全速运行；'
               '子程序返回后立即撞上断点，就停在下一条指令上。不是这三类指令时退化为普通单步。'
               '注意：判断只看 IP 处首字节，带前缀（如 26 E8）的 CALL 识别不了，会退化为单步。'))

    S.append(P('5.5　NMI 紧急停机', H2))
    S.append(P('板上的 NMI 按键接到 CPU 的 NMI 引脚，INT 2 入口在任何时候都能打断用户程序（包括关中断状态下）。'
               '入口先判断 STATE：若中断来自监控程序自身（STATE=0）则直接返回，避免命令执行到一半被打断；'
               '来自用户程序（STATE=1）才切换到监控栈、保存现场、显示寄存器。'))

    S.append(P('5.6　地址解析与 16 位限制', H2))
    S.append(P('命令里的段:偏移由 LIN16 折算成线性地址：线性 = 段×16 + 偏移。8088 的通用寄存器只有 16 位，'
               '折算结果装不进一个寄存器就溢出，所以 BDM 在折算式里先判段 &gt; 0FFFH、再判加法进位，'
               '溢出即报“参数错误(地址须在 0000-FFFF 线性范围内)”。'
               '这正是 F000:0000（线性 F0000H）无法作为 D/E/G 参数的原因——不是遗漏，而是 16 位寻址的硬限制；'
               '要看 ROM 内容请查 bdm.lst 或源码。'))

    S.append(P('5.7　中断入口（源码摘录）', H2))
    S.append(code('TRAP_STUB 3                     ; INT3 断点入口, 参数=停机原因\n'
                  '        push ax / bx / cx / dx / si / di / bp / ds / es\n'
                  '        mov  ax,ss / mov bx,sp / xor cx,cx / mov es,cx\n'
                  '        mov  [es:TMP_SS],ax / mov [es:TMP_SP],bx\n'
                  '        cmp  byte [es:STATE],ST_MON\n'
                  '        je   back               ; 中断来自监控自身 → 原样返回\n'
                  '        mov  byte [es:CAUSE],3\n'
                  '        mov  ss,cx / mov sp,MONSTK / mov ds,cx / cld\n'
                  '        jmp  TRAP_SAVE          ; 复制现场到 REGS → TRAP_STOP'))
    S.append(P('完整实现见 bdm_utf8.asm 第 240-400 行（宏 TRAP_STUB、TRAP_SAVE、TRAP_STOP、RESUME）。'))


    # ------------------------------------------------------------------ 6
    S.append(P('6　汇编、烧写与验证', H1))
    S.append(P('6.1　汇编', H2))
    S.append(P('源码用 NASM 汇编（工程自带的 NASM 2.07 即可），一条命令出镜像：'))
    S.append(code('nasm -f bin bdm.asm -o bdm.bin -l bdm.lst\n'
                  '或双击 make.bat（内部调用 build.py：bdm_utf8.asm → GBK 的 bdm.asm → bdm.bin）'))
    S.append(P('两个必须注意的地方：'))
    S.extend(bullets([
        '源码头部有 <font face="CNB">CPU 8086</font>：不加这一行，NASM 会把远处的条件跳转编成 386 的 0F 8x 两字节形式，8088 上会执行成别的指令。'
        '为了在 8086 的 8 位短跳范围内跳远，程序用自定义宏 <font face="CNB">JG 条件, 目标</font>（反条件短跳 + JMP 跳板）。',
        '中文提示必须按 GBK 编码写入 ROM，否则串口终端乱码。bdm.asm 就是 GBK 版本；改代码请改 bdm_utf8.asm 再运行 build.py 重新生成。',
    ]))

    S.append(P('6.2　镜像结构', H2))
    S.append(table(['偏移', '内容'], [
        ['0000H-154AH', '程序代码与数据（5451 字节）'],
        ['154BH-FFEFH', '填充 0FFH（约 59.7KB 空闲，可继续加命令）'],
        ['FFF0H-FFF4H', 'EA 00 00 00 F0，即 JMP FAR F000:0000（与原 boot 完全一致）'],
    ], [32 * mm, 138 * mm]))
    S.append(P('烧写时把 bdm.bin 整体写入 64KB EPROM/FLASH 的 00000H-0FFFFH；ROM 在板上映射到 F0000H-FFFFFH，'
               '所以镜像偏移 0 对应 CPU 看到的 F000:0000。烧写方式与原 boot2022 完全相同（编程器或出厂烧写工具）。'))

    S.append(P('6.3　无板卡时的仿真验证（可选）', H2))
    S.append(P('随附 tools/emu.py 用 Unicorn 模拟 8088 + PC16550 + 8255 + LED，可以在没有硬件时把全部命令跑一遍：'))
    S.append(code('cd tools\n'
                  'python test_all.py        ; 16 条命令的全量回归, 逐条打印实际输出\n'
                  'python demo_session.py    ; 生成一次调试会话实录 demo/session.txt\n'
                  'python test_compat.py     ; 验证 01F0 段老工程的兼容流程'))
    S.append(P('仿真环境只能证明指令级行为正确，不能替代真机的时序与电气验证——真机 bring-up 仍按第 7 节逐条走。', NOTE))


    # ------------------------------------------------------------------ 7
    S.append(P('7　上板调试（bring-up）12 步', H1))
    S.append(P('烧好 ROM、板上电、串口助手连好后，按顺序做下面 12 步，每步都有明确的预期输出。'
               '任何一步不符，先停在这一步排查，不要继续往下走。'))
    S.append(table(['步', '操作', '预期结果', '不符时先查'], [
        ['1', '复位（或上电）', '串口出现 BDM&gt; 提示符与横幅', '串口参数 9600 8N1、CH340 驱动、ROM 是否烧对'],
        ['2', '输入 ?', '打印 16 行命令表，中文正常', '若中文乱码：ROM 里是 UTF-8 版，用 GBK 版重新烧写'],
        ['3', '输入 R', '12 个寄存器，IP=2000、SP=7FFE、CS=0000', '变量区被覆盖：检查有没有程序写 0400H'],
        ['4', '输入 D 0 10', '全 00，第 4-7 字节为 INT1 向量（偏移+CS=F000）', 'INT 向量未装：复位流程是否被跳过'],
        ['5', '输入 V', 'LED 逐位流水，数码管显示 8088', '74LS138 译码、8255 控制字、段码极性'],
        ['6', '输入 I 200 后 O 200 FF', '先读到某值，写后 LED 全亮', '8255 片选与地址线'],
        ['7', 'B 2000 4 + 发 01 02 03 04', '接收 0004 字节，起始地址 2000', '发送时字符间隔太小，加大到 50ms'],
        ['8', 'D 2000 8', '2000: 01 02 03 04 00 ...', '下载未落盘：确认 B 命令后真的发了数据'],
        ['9', 'L + 发 demo_g.hex', '装载完成, 地址范围 2000-200F', 'HEX 文件编码、行尾 CRLF'],
        ['10', 'G 200A', '** 停机 ** 断点，IP=200A，AX=0001，CX=0003', '断点没命中：CS:IP 与断点地址不在同一物理地址'],
        ['11', 'T 与 P =2007', 'T 后 IP=2005；P 后 IP=200A 且显示“单步(越过 CALL/INT)”', 'TF 未生效：FLAGS 被程序改写'],
        ['12', 'G 后按板上 NMI 键', '立刻停机，显示 ** 停机 ** NMI 按键 与现场', 'NMI 未接或 INT2 向量被程序改掉'],
    ], [8 * mm, 42 * mm, 66 * mm, 54 * mm]))

    S.append(Spacer(1, 4 * mm))
    S.append(P('第 10-12 步用的演示程序（demo/demo_g.asm，org 2000h）：', BODY))
    S.append(code('        org  2000h\n'
                  '        mov  cx,3          ; 2000  B9 03 00\n'
                  '        mov  al,0          ; 2003  B0 00\n'
                  'next:   inc  al            ; 2005  FE C0\n'
                  '        call sub1          ; 2007  E8 04 00\n'
                  '        loop next          ; 200A  E2 F9\n'
                  '        nop                ; 200C  90\n'
                  '        hlt                ; 200D  F4\n'
                  'sub1:   nop                ; 200E  90\n'
                  '        ret                ; 200F  C3'))

    S.append(PageBreak())

    # ------------------------------------------------------------------ 8
    S.append(P('8　已知限制与注意事项', H1))
    items = [
        ['地址范围', '只能 0000H-FFFFH 线性地址；ROM（F0000H 以上）不可直接读写，见 5.6。'],
        ['保留区', '用户程序不得占用 0400H-05FFH（变量区）与 0600H-1FFEH（监控栈），否则任何命令都可能把程序打乱。'],
        ['断点数量', '最多 4 个，且必须在 RAM 内、落在指令首字节。'],
        ['中断向量', 'INT1/INT2/INT3 被监控占用；用户程序不可改写，否则断点、单步、NMI 失效。'],
        ['标志位', '运行用户程序时 TF 必须为 0（G 会主动清零）；用户程序若自行置 TF 会立刻触发单步停机。'],
        ['B 命令', '无校验和、无握手，长度靠自己保证；建议优先用 L（HEX 有校验和）。'],
        ['P 命令', '只识别 IP 处首字节为 E8/9A/CD 的情形，带前缀的 CALL 会退化为单步。'],
        ['串口', '全程轮询（不用中断），发送端必须留字符间隔；BDM 不会主动流控。'],
        ['掉电', '变量区在 RAM，掉电即失；BDM 不保存任何设置。'],
        ['自检 V', '按 8255 A 口段码、B 口位选的常见接法编写（段码 80/C0/80/80，位选 7F/BF/DF/EF 反相有效），'
                   '若你的板子数码管极性相反，改 SEGCODE/SEGSEL 两张表即可。'],
    ]
    S.append(table(['项目', '说明'], items, [22 * mm, 148 * mm]))

    S.append(P('8.1　常见问题', H2))
    S.append(table(['现象', '原因与处理'], [
        ['命令表中文乱码', 'ROM 里烧的是 UTF-8 版本；重新烧 bdm.bin（GBK）'],
        ['G 之后程序跑飞、按 NMI 也停不下', '用户程序把 INT2 向量改掉了，或改写了 0000:0008 附近；复位重来，检查程序是否动了向量表'],
        ['设断点没反应', '断点地址写的是另一段的偏移（物理地址不同）；用 D 确认物理地址处确实是指令首字节'],
        ['T 单步后立刻又停在同一处', '该地址上仍有断点残留（正常流程会撤除）；用 D 看该字节是否为 CCH'],
        ['L 报 HEX 记录错误', '文件里有 02/04 以外的记录类型或被终端加了额外字符；用 bin2hex.py 重新生成'],
        ['B 接收长度不对', '发送端字符间隔太小丢字节；减小波特率或加大间隔后重发'],
    ], [42 * mm, 128 * mm]))

    S.append(PageBreak())

    # ------------------------------------------------------------------ 附录 A
    S.append(P('附录 A　命令速查表', H1))
    S.append(code(
        '?                 显示命令表\n'
        'R                 显示全部寄存器\n'
        'R 寄存器 [值]      查看/修改寄存器        R AX 1234\n'
        'D [地址 [长度]]    显示内存, 缺省 128 字节  D 2000 40\n'
        'E 地址 [字节..]    修改内存, 只给地址则逐字节交互\n'
        'F 起始 结束 值     填充(含结束地址)      F 3000 30FF 00\n'
        'M 源 目的 长度     块搬移(处理重叠)       M 2000 2010 20\n'
        'S 起始 结束 值..   搜索字节串(≤4 字节)    S 2000 20FF 55 AA\n'
        'H 值1 值2         十六进制和/差          H 1234 000F\n'
        'G [=地址] [断点..] 运行, 最多 4 断点      G =2000 2007\n'
        'T [=地址] [步数]   单步                  T 3\n'
        'P [=地址]         单步越过 CALL/INT      P =2007\n'
        'L                 接收 Intel HEX 文件\n'
        'B [地址 [长度]]    接收二进制, 无长度则 4×55H 结束\n'
        'I 端口            读端口                I 200\n'
        'O 端口 值         写端口                O 200 FF\n'
        'V                 硬件自检(LED + 数码管)\n'
        'NMI 按键           运行中紧急停机'))

    # ------------------------------------------------------------------ 附录 B
    S.append(P('附录 B　一次完整的调试会话', H1))
    S.append(P('下面是从复位开始、装载演示程序、下断点、单步、越过子程序的实际终端输出（由 tools/emu.py 仿真录制，'
               '与真机输出一致）：'))
    txt = ''
    if os.path.isfile(SESSION):
        with open(SESSION, encoding='utf-8') as f:
            txt = f.read()
        txt = txt.replace('\t', '    ')
        # 去掉连续空行
        lines, prev_blank = [], False
        for ln in txt.split('\n'):
            blank = not ln.strip()
            if blank and prev_blank:
                continue
            lines.append(ln.rstrip())
            prev_blank = blank
        txt = '\n'.join(lines).strip('\n')
    # 会话较长, 按提示符切成几块, 让每块都能落在当前页, 避免整页空白
    marks = ['\nBDM>D 2000 10', '\nBDM>G 200A', '\nBDM>T']
    chunks, rest = [], txt
    for m in marks:
        h, sep, t = rest.partition(m)
        if sep:
            chunks.append(h)
            rest = sep + t
    chunks.append(rest)
    chunks = [c.strip('\n') for c in chunks if c.strip()]
    if chunks:
        for i, c in enumerate(chunks):
            if i:
                S.append(Spacer(1, 2 * mm))
            S.append(code(c, width=170 * mm))
    else:
        S.append(code('(无会话实录)', width=170 * mm))


    # ------------------------------------------------------------------ 附录 C
    S.append(P('附录 C　变量区与现场帧', H1))
    S.append(P('变量区固定在 0000:0400-0000:05FF，全部用 DS=0000 访问。二次开发加变量时，务必在 0118H 之后追加并更新本文档。'))
    S.append(table(['偏移', '符号', '长度', '用途'], [
        ['000H', 'REGS', '24B', '用户寄存器现场帧（ES DS BP DI SI DX CX BX AX IP CS FLAGS）'],
        ['018H', 'TMP_SS/TMP_SP', '4B', '中断入口暂存的原 SS:SP'],
        ['01CH', 'IMG_SS/IMG_SP', '4B', '用户栈段与栈指针（RESUME 用）'],
        ['020H', 'STATE', '1B', '0=在监控程序中，1=在用户程序中'],
        ['021H', 'CAUSE', '1B', '停机原因 1=单步 2=NMI 3=断点'],
        ['022H', 'STEPCNT', '2B', '剩余单步次数'],
        ['024H', 'BRKCNT', '2B', '当前已安装断点个数'],
        ['026H', 'BRKLIN', '8B', '断点线性地址表（4 个）'],
        ['02EH', 'BRKOLD', '4B', '断点处被替换的原字节'],
        ['032H', 'ARGC', '2B', '命令参数个数'],
        ['034H', 'EQFLAG', '1B', '0=无"=" 1=刚读到"=" 2=已取起始地址'],
        ['036H', 'ARGV', '12B', '参数值表（6 个 16 位数）'],
        ['042H-050H', 'NUM/LINEP/CMDLEN/HEXSTART/HEXEND/DUMPPTR/TMPW/REGTGT', '各 2B', '解析与命令内部暂存'],
        ['052H', 'CMDBUF', '96B', '命令行缓冲区'],
        ['0B2H', 'HEXBUF', '64B', 'HEX 行缓冲区'],
        ['0F2H', 'RUNCS/RUNIP', '4B', '"="后的起始段:偏移'],
        ['0F6H-0FAH', 'ESCFLAG/TMP2/TMP3', '各 2B', 'ESC 检测与临时量'],
        ['0FCH', 'ASCBUF', '16B', 'D 命令 ASCII 缓冲'],
        ['10CH', 'HB1/HB2', '2B', '半字节与字符暂存'],
        ['10EH', 'PATBUF/PATLEN', '5B', 'S 命令模式缓冲'],
        ['114H', 'EPEND', '1B', 'E 逐字节编辑预读字符'],
        ['116H', 'PFLAG', '1B', 'P 命令用临时断点标志'],
    ], [18 * mm, 62 * mm, 14 * mm, 76 * mm]))

    # ------------------------------------------------------------------ 附录 D
    S.append(P('附录 D　二次开发：增加一条命令', H1))
    S.append(P('以增加 “Z 清零内存” 为例，四步即可：'))
    S.extend(bullets([
        '在 CMD_TAB 命令分发表里加一项：字符 Z 对应 CMD_Z 的偏移；',
        '实现 CMD_Z：调用 PARSE 取参数（失败跳 CMD_ERR），然后循环写 0；',
        '在帮助表里加一行说明（注意列对齐，终端按等宽字体显示）；',
        '若返回值需要提示，在消息区新增 msgZok，用 PUTS 输出（GBK 中文）。',
    ]))
    S.append(code('CMD_Z:\n'
                  '        call    PARSE\n'
                  '        JG      c, CMD_ERR           ; 参数不足/非法\n'
                  '        mov     bx,[ARGV]            ; 起址\n'
                  '        mov     cx,[ARGV+2]          ; 长度\n'
                  '        jcxz    .z_done\n'
                  '.z_l:   mov     byte [bx],0\n'
                  '        inc     bx\n'
                  '        loop    .z_l\n'
                  '.z_done:\n'
                  '        ret'))
    S.append(P('注意三点：8086 没有 <font face="CNB">[bx+si+disp]</font> 之外的花样寻址，'
               '两台指针要并行遍历时得各用一个寄存器并同时 inc；'
               '远距离条件跳转必须用 JG 宏；所有文字常量都要是 GBK。'))

    doc.build(S)
    print('PDF 已生成: %s' % OUT)


if __name__ == '__main__':
    build()
