;==============================================================================
; 文件名   : bdm.asm
; 目标板   : BL2000 8088 单板机 (8088 CPU / 32KB RAM / 64KB ROM)
; 程序功能 : ROM 驻留的 Bootloader + DEBUG 调试监控程序 (Monitor)
;            在原有"串口下载并跳转执行"功能基础上, 增加寄存器/内存查看与修改、
;            断点、单步、端口读写、数据块操作、硬件自检等调试功能。
;
; 存储布局 : ROM  F000:0000 - F000:FFFF (64KB, 复位向量 FFFF0 远跳到 F000:0000)
;            RAM  0000:0000 - 0000:7FFF (32KB)
;            0000:0400 - 0000:05FF 监控程序变量区
;            0000:0600 - 0000:1FFF 监控程序栈区(保留, 用户程序请勿占用)
;            0000:2000 - 0000:7FFF 用户程序区(默认装载地址 2000h)
;
; 串    口 : PC16550 端口 0100h-0107h (板上 01F0h-01F7h 为同一组寄存器的别名)
;            9600bps 8N1 (18.432MHz 时钟, 分频值 120)
;
; 汇    编 : nasm -f bin bdm.asm -o bdm.bin -l bdm.lst     (见 make.bat)
; 版    本 : V1.0   2026-12-26
;==============================================================================
;
; 命令一览(在串口终端里输入, 回车执行):
;   ?                显示帮助
;   R                显示全部寄存器
;   R 寄存器 [值]     查看/修改单个寄存器, 如 R AX 1234 / R SP 7F00
;   D [地址 [长度]]   显示内存(十六进制 + ASCII), 默认从上次地址起 128 字节
;   E 地址 [字节..]   修改内存, 只给地址则逐字节交互修改
;   F 起始 结束 值    填充内存(含结束地址)
;   M 源 目的 长度    搬移内存块(自动处理重叠)
;   S 起始 结束 值..  搜索字节串(最多 4 字节), 打印匹配地址
;   H 值1 值2        十六进制求和与求差
;   G [=地址] [断点..] 运行程序, 最多 4 个断点
;   T [=地址] [步数]  单步执行
;   P [=地址]        单步越过 CALL/INT 指令
;   L                接收 Intel HEX 文件装入内存
;   B [地址 [长度]]   接收原始二进制数据(不给长度时以连续 4 个 55H 结束)
;   I 端口           读端口
;   O 端口 值        写端口
;   V                硬件自检(LED 流水灯 + 8255 数码管)
;   地址可写成 2000 或 01F0:0100 形式, 缺省段为 0000
;==============================================================================
        BITS 16
        CPU     8086                ; 只生成 8086 指令(禁止 386 的 0F 8x 近条件跳转)

;-----------------------------------------------------------------------------
; 远条件跳转宏: 8086 的条件跳转只有 8 位相对位移, 目标较远时用"反条件短跳 + JMP"
;   用法:  JG c, CMD_ERR      (c/z/nz/a/ae/be/s/ns/o/no)
;-----------------------------------------------------------------------------
%macro JG 2
  %ifidni %1,c
        jnc     %%skip
  %elifidni %1,z
        jnz     %%skip
  %elifidni %1,nz
        jz      %%skip
  %elifidni %1,a
        jbe     %%skip
  %elifidni %1,ae
        jb      %%skip
  %elifidni %1,be
        ja      %%skip
  %elifidni %1,s
        jns     %%skip
  %elifidni %1,ns
        js      %%skip
  %elifidni %1,o
        jno     %%skip
  %elifidni %1,no
        jo      %%skip
  %else
        %error  不支持的跳转条件: %1
  %endif
        jmp     %2
%%skip:
%endmacro

        ORG  0

;------------------------------------------------------------------------------
; 端口定义
;------------------------------------------------------------------------------
UART_BASE  equ 0100h            ; PC16550 基址 (01F0h 为别名)
U_RBR      equ UART_BASE+0      ; 接收缓冲 / 发送保持 / 除数字低
U_THR      equ UART_BASE+0
U_IER      equ UART_BASE+1      ; 中断允许 / 除数字高
U_FCR      equ UART_BASE+2      ; FIFO 控制
U_LCR      equ UART_BASE+3      ; 线路控制
U_MCR      equ UART_BASE+4      ; MODEM 控制
U_LSR      equ UART_BASE+5      ; 线路状态
LSR_DR     equ 01h              ; 数据就绪
LSR_THRE   equ 20h              ; 发送保持寄存器空
BAUD_DIV   equ 120              ; 9600bps 分频值

P8255A     equ 0200h            ; 8255 A 口(数码管段码)
P8255B     equ 0201h            ; 8255 B 口(数码管位选)
P8255C     equ 0202h            ; 8255 C 口(按键输入)
P8255K     equ 0203h            ; 8255 控制口
LED_PORT   equ 0000h            ; 8 只 LED (板上 0800h 为别名)

;------------------------------------------------------------------------------
; RAM 变量区 (0000:0400 - 0000:05FF), 一律用 DS=0000 段访问; 注意各 equ 不得重叠
;------------------------------------------------------------------------------
VARS       equ 0400h

REGS       equ VARS+000h        ; 保存的用户寄存器现场(12 个字, 顺序见下)
R_ES       equ REGS+00
R_DS       equ REGS+02
R_BP       equ REGS+04
R_DI       equ REGS+06
R_SI       equ REGS+08
R_DX       equ REGS+10
R_CX       equ REGS+12
R_BX       equ REGS+14
R_AX       equ REGS+16
R_IP       equ REGS+18
R_CS       equ REGS+20
R_FL       equ REGS+22

TMP_SS     equ VARS+018h        ; 中断入口暂存 SS
TMP_SP     equ VARS+01Ah        ; 中断入口暂存 SP
IMG_SS     equ VARS+01Ch        ; 用户栈段
IMG_SP     equ VARS+01Eh        ; 用户栈指针
STATE      equ VARS+020h        ; 0=在监控程序中 1=在用户程序中
CAUSE      equ VARS+021h        ; 停机原因 1=单步 2=NMI 3=断点
STEPCNT    equ VARS+022h        ; 剩余单步次数
BRKCNT     equ VARS+024h        ; 断点个数
BRKLIN     equ VARS+026h        ; 断点地址表(4 个字, 线性地址)
BRKOLD     equ VARS+02Eh        ; 断点处原字节(4 个)
ARGC       equ VARS+032h        ; 参数个数
EQFLAG     equ VARS+034h        ; 0=无"=" 1=刚读到"=" 2=已取起始地址
ARGV       equ VARS+036h        ; 参数表(6 个字)
NUM        equ VARS+042h
LINEP      equ VARS+044h        ; 命令行解析指针
CMDLEN     equ VARS+046h
HEXSTART   equ VARS+048h        ; HEX 装载起址
HEXEND     equ VARS+04Ah        ; HEX 装载止址
DUMPPTR    equ VARS+04Ch        ; D 命令续显地址
TMPW       equ VARS+04Eh        ; 通用暂存
REGTGT     equ VARS+050h        ; R 命令目标单元地址
CMDBUF     equ VARS+052h        ; 命令行缓冲区(96 字节)
CMDBUFMAX  equ 96
HEXBUF     equ VARS+0B2h        ; HEX 行缓冲区(64 字节)
RUNCS      equ VARS+0F2h        ; "=" 后的起始段
RUNIP      equ VARS+0F4h        ; "=" 后的起始偏移
ESCFLAG    equ VARS+0F6h
TMP2       equ VARS+0F8h
TMP3       equ VARS+0FAh
ASCBUF     equ VARS+0FCh        ; D 命令 ASCII 缓冲(16 字节)
HB1        equ VARS+10Ch        ; 半字节/字符暂存
HB2        equ VARS+10Dh
PATBUF     equ VARS+10Eh        ; S 命令模式缓冲(4 字节)
PATLEN     equ VARS+112h        ; S 命令模式长度
EPEND      equ VARS+114h        ; E 逐字节编辑: 预读的字符
PFLAG      equ VARS+116h        ; P 命令用临时断点实现, 置 1 以便停机时区分原因

MONSTK     equ 1FFEh            ; 监控程序栈顶(0000:1FFE)
ST_MON     equ 0
ST_USER    equ 1

;==============================================================================
; 复位入口: 上电后 CPU 从 FFFF0 取指令, 那里是一条远跳转, 跳到 F000:0000
;==============================================================================
rom_start:
        cli
        cld
        xor     ax,ax
        mov     ds,ax
        mov     es,ax
        mov     ss,ax
        mov     sp,MONSTK
        mov     byte [STATE],ST_MON

        ;--- 变量初值 ---
        mov     word [STEPCNT],0
        mov     word [BRKCNT],0
        mov     word [DUMPPTR],2000h
        mov     word [HEXSTART],0FFFFh
        mov     word [HEXEND],0
        mov     byte [EQFLAG],0
        mov     byte [ESCFLAG],0

        ;--- 用户寄存器现场缺省值: CS:IP = 0000:2000, SP = 0000:7FFE ---
        mov     word [R_AX],0
        mov     word [R_BX],0
        mov     word [R_CX],0
        mov     word [R_DX],0
        mov     word [R_SI],0
        mov     word [R_DI],0
        mov     word [R_BP],0
        mov     word [R_DS],0
        mov     word [R_ES],0
        mov     word [R_CS],0
        mov     word [R_IP],2000h
        mov     word [R_FL],0202h       ; IF=1
        mov     word [IMG_SS],0
        mov     word [IMG_SP],7FFEh

        ;--- 串口初始化 ---
        call    UART_INIT

        ;--- 安装中断向量: INT1(单步) INT2(NMI) INT3(断点) ---
        mov     ax,TRAP_INT1
        mov     bx,1
        call    SET_VEC
        mov     ax,TRAP_NMI
        mov     bx,2
        call    SET_VEC
        mov     ax,TRAP_INT3
        mov     bx,3
        call    SET_VEC

        ;--- 欢迎信息 ---
        mov     si,msgBanner
        call    PUTS
        jmp     CMD_LOOP

;------------------------------------------------------------------------------
; 安装中断向量: AX=入口偏移, BX=中断号
;------------------------------------------------------------------------------
SET_VEC:
        push    ax
        push    bx
        push    es
        push    di
        mov     di,ax
        xor     ax,ax
        mov     es,ax
        shl     bx,1
        shl     bx,1
        mov     [es:bx],di
        mov     ax,cs
        mov     [es:bx+2],ax
        pop     di
        pop     es
        pop     bx
        pop     ax
        ret

;==============================================================================
; 中断入口宏: 保护现场 → 切换到监控栈 → 判断是否在监控程序中
; %1 = 停机原因
; 现场布局(栈顶起): ES DS BP DI SI DX CX BX AX IP CS FLAGS
;==============================================================================
%macro TRAP_STUB 1
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    di
        push    bp
        push    ds
        push    es
        mov     ax,ss
        mov     bx,sp
        xor     cx,cx
        mov     es,cx                   ; ES=0, 可访问变量区
        mov     [es:TMP_SS],ax
        mov     [es:TMP_SP],bx
        cmp     byte [es:STATE],ST_MON
        je      %%back                 ; 中断来自监控程序本身 → 立即返回
        mov     byte [es:CAUSE],%1
        mov     ss,cx                   ; 切换到监控栈
        mov     sp,MONSTK
        mov     ds,cx
        cld
        jmp     TRAP_SAVE
%%back: mov     ss,ax
        mov     sp,bx
        pop     es
        pop     ds
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        iret
%endmacro

TRAP_INT1:                              ; 单步(TF)引发的中断
        TRAP_STUB 1

TRAP_NMI:                               ; NMI 按键 → 让运行中的程序停下来
        TRAP_STUB 2

TRAP_INT3:                              ; 断点 0CCh
        TRAP_STUB 3

;------------------------------------------------------------------------------
; 把用户栈上的现场复制到 REGS, 然后分派
;------------------------------------------------------------------------------
TRAP_SAVE:
        mov     si,[TMP_SP]
        mov     di,REGS
        mov     ax,[TMP_SS]
        mov     [IMG_SS],ax
        mov     bx,[TMP_SP]             ; 现场占 24 字节, 换算成中断前的 SP
        add     bx,24
        mov     [IMG_SP],bx
        mov     ds,ax                   ; DS:SI = 用户栈上的现场
        mov     cx,12
        rep     movsw
        xor     ax,ax
        mov     ds,ax
        mov     es,ax

        mov     al,[CAUSE]
        cmp     al,3
        je      .ts_brk
        jmp     TRAP_STOP               ; 单步 / NMI
.ts_brk:
        ; 确认停下来的地址确实是本监控程序埋的断点, 是则 IP 回退 1
        mov     ax,[R_IP]
        dec     ax
        mov     dx,[R_CS]
        call    LIN16
        jc      .ts_brk_n
        call    FIND_BRK
        jc      .ts_brk_n
        dec     word [R_IP]
.ts_brk_n:
;       jmp     TRAP_STOP

;------------------------------------------------------------------------------
; 停机后的公共处理: 撤断点 → 显示寄存器 → 决定继续单步还是回到提示符
;------------------------------------------------------------------------------
TRAP_STOP:
        call    UNBRK_ALL               ; 恢复所有断点字节
        call    UART_INIT               ; 用户可能改过串口, 重新初始化
        call    CRLF
        mov     si,msgHalt
        call    PUTS
        mov     al,[CAUSE]
        cmp     al,3
        jne     .stop_s1
        cmp     byte [PFLAG],0
        je      .stop_brk
        mov     byte [PFLAG],0
        mov     si,msgStepP
        jmp     .stop_reason
.stop_brk:
        mov     si,msgBrk
        jmp     .stop_reason
.stop_s1:
        cmp     al,1
        jne     .stop_s3
        mov     si,msgStep
        jmp     .stop_reason
.stop_s3:
        mov     si,msgNmi
.stop_reason:
        call    PUTS
        call    SHOW_REGS
        cmp     byte [CAUSE],1
        jne     .stop_here
        dec     word [STEPCNT]
        cmp     word [STEPCNT],0
        jg      .go_on
.stop_here:
        mov     word [STEPCNT],0
        jmp     CMD_LOOP
.go_on:
        or      word [R_FL],0100h       ; 继续单步
        jmp     RESUME

;------------------------------------------------------------------------------
; 恢复现场并运行用户程序
;   把 REGS 写回用户栈, 再切换 SS:SP 并按顺序弹出, 最后 IRET
;------------------------------------------------------------------------------
RESUME:
        mov     byte [STATE],ST_USER
        cld
        mov     si,REGS
        mov     di,[IMG_SP]
        sub     di,24                   ; 现场放在 SP-24 处
        mov     ax,[IMG_SS]
        mov     es,ax
        mov     cx,12
        rep     movsw
        mov     bx,[IMG_SP]
        sub     bx,24
        xor     ax,ax
        mov     ds,ax
        mov     ss,[IMG_SS]
        mov     sp,bx
        pop     es
        pop     ds
        pop     bp
        pop     di
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        iret

;==============================================================================
; 监控主循环
;==============================================================================
CMD_LOOP:
        cli
        cld
        xor     ax,ax
        mov     ds,ax
        mov     es,ax
        mov     ss,ax
        mov     sp,MONSTK
        mov     byte [STATE],ST_MON
        mov     byte [ESCFLAG],0
        mov     si,msgPrompt
        call    PUTS
        call    GETLINE
        call    DISPATCH
        jmp     CMD_LOOP

;------------------------------------------------------------------------------
; 命令分派
;------------------------------------------------------------------------------
DISPATCH:
        mov     si,CMDBUF
        call    SKIPSP
        mov     al,[si]
        or      al,al
        jz      .dp_ret
        call    UPPER
        inc     si
        mov     [LINEP],si
        cmp     al,'?'
        JG      z, CMD_HELP
        cmp     al,'R'
        JG      z, CMD_R
        cmp     al,'D'
        JG      z, CMD_D
        cmp     al,'E'
        JG      z, CMD_E
        cmp     al,'F'
        JG      z, CMD_F
        cmp     al,'M'
        JG      z, CMD_M
        cmp     al,'S'
        JG      z, CMD_S
        cmp     al,'H'
        JG      z, CMD_H
        cmp     al,'G'
        JG      z, CMD_G
        cmp     al,'T'
        JG      z, CMD_T
        cmp     al,'P'
        JG      z, CMD_P
        cmp     al,'L'
        JG      z, CMD_L
        cmp     al,'B'
        JG      z, CMD_B
        cmp     al,'I'
        JG      z, CMD_I
        cmp     al,'O'
        JG      z, CMD_O
        cmp     al,'V'
        JG      z, CMD_V
        mov     si,msgBadCmd
        call    PUTS
.dp_ret:
        ret

;==============================================================================
; 基本输入输出
;==============================================================================

;------------------------------------------------------------------------------
; AL=字符, 输出到串口
;------------------------------------------------------------------------------
PUTCH:
        push    dx
        push    ax
        mov     dx,U_LSR
.putch_w:
        in      al,dx
        test    al,LSR_THRE
        jz      .putch_w
        pop     ax
        mov     dx,U_THR
        out     dx,al
        pop     dx
        ret

;------------------------------------------------------------------------------
; SI=字符串偏移(在 ROM 中, 以 0 结尾)
;------------------------------------------------------------------------------
PUTS:
        push    ax
        push    si
.puts_l:
        mov     al,[cs:si]
        or      al,al
        jz      .puts_e
        call    PUTCH
        inc     si
        jmp     .puts_l
.puts_e:
        pop     si
        pop     ax
        ret

CRLF:
        push    ax
        mov     al,13
        call    PUTCH
        mov     al,10
        call    PUTCH
        pop     ax
        ret

SP2:
        mov     al,' '
        call    PUTCH
        mov     al,' '
        call    PUTCH
        ret

;------------------------------------------------------------------------------
; AL=字节 → 输出两位十六进制
;------------------------------------------------------------------------------
PUTHEXB:
        push    ax
        push    cx
        mov     cl,al
        shr     al,1
        shr     al,1
        shr     al,1
        shr     al,1
        call    PUTNIB
        mov     al,cl
        call    PUTNIB
        pop     cx
        pop     ax
        ret

PUTNIB:
        and     al,0Fh
        cmp     al,10
        jb      .pn_d
        add     al,'A'-10
        jmp     .pn_p
.pn_d:  add     al,'0'
.pn_p:  call    PUTCH
        ret

;------------------------------------------------------------------------------
; AX=字 → 输出四位十六进制
;------------------------------------------------------------------------------
PUTHEXW:
        push    ax
        mov     al,ah
        call    PUTHEXB
        pop     ax
        push    ax
        call    PUTHEXB
        pop     ax
        ret

;------------------------------------------------------------------------------
; 等待接收 1 个字符 → AL
;------------------------------------------------------------------------------
GETCH:
        push    dx
.getch_w:
        mov     dx,U_LSR
        in      al,dx
        test    al,LSR_DR
        jz      .getch_w
        mov     dx,U_RBR
        in      al,dx
        pop     dx
        ret

;------------------------------------------------------------------------------
; AL=字符 → AL=0..15, CF=1 表示不是十六进制数字
;------------------------------------------------------------------------------
HEXVAL:
        cmp     al,'0'
        jb      .hv_bad
        cmp     al,'9'
        jbe     .hv_dig
        and     al,0DFh
        cmp     al,'A'
        jb      .hv_bad
        cmp     al,'F'
        ja      .hv_bad
        sub     al,'A'-10
        clc
        ret
.hv_dig:
        sub     al,'0'
        clc
        ret
.hv_bad:
        stc
        ret

;------------------------------------------------------------------------------
; AL 转大写
;------------------------------------------------------------------------------
UPPER:
        cmp     al,'a'
        jb      .up_r
        cmp     al,'z'
        ja      .up_r
        sub     al,20h
.up_r:  ret

;------------------------------------------------------------------------------
; 跳过空格: SI 前进到第一个非空格
;------------------------------------------------------------------------------
SKIPSP:
        mov     al,[si]
        cmp     al,' '
        jne     .ss_done
        inc     si
        jmp     SKIPSP
.ss_done:
        ret

;------------------------------------------------------------------------------
; 读一行到 CMDBUF(回显, 支持退格和 ESC 清行)
; 回: CMDLEN=长度, ESCFLAG=1 表示按过 ESC
;------------------------------------------------------------------------------
GETLINE:
        mov     word [CMDLEN],0
        mov     di,CMDBUF
.gl_l:
        call    GETCH
        cmp     al,13
        je      .gl_done
        cmp     al,10
        je      .gl_l
        cmp     al,8
        je      .gl_bs
        cmp     al,127
        je      .gl_bs
        cmp     al,27
        je      .gl_esc
        cmp     al,20h
        jb      .gl_l
        cmp     word [CMDLEN],CMDBUFMAX-1
        jae     .gl_l
        stosb
        inc     word [CMDLEN]
        call    PUTCH
        jmp     .gl_l
.gl_bs:
        cmp     word [CMDLEN],0
        je      .gl_l
        dec     word [CMDLEN]
        dec     di
        call    BSCHAR
        jmp     .gl_l
.gl_esc:
        mov     byte [ESCFLAG],1
.gl_escl:
        cmp     word [CMDLEN],0
        je      .gl_done
        dec     word [CMDLEN]
        dec     di
        call    BSCHAR
        jmp     .gl_escl
.gl_done:
        mov     byte [di],0
        call    CRLF
        ret

BSCHAR:
        mov     al,8
        call    PUTCH
        mov     al,' '
        call    PUTCH
        mov     al,8
        call    PUTCH
        ret

;==============================================================================
; 串口初始化 (9600, 8N1)
;==============================================================================
UART_INIT:
        push    ax
        push    dx
        mov     dx,U_LCR
        mov     al,80h                  ; DLAB=1, 访问除数字
        out     dx,al
        mov     dx,U_RBR                ; DLL
        mov     al,BAUD_DIV
        out     dx,al
        mov     dx,U_IER                ; DLM
        xor     al,al
        out     dx,al
        mov     dx,U_LCR
        mov     al,03h                  ; 8 数据位, 1 停止位, 无校验
        out     dx,al
        mov     dx,U_FCR
        mov     al,07h                  ; 使能并清空 FIFO
        out     dx,al
        mov     dx,U_MCR
        mov     al,03h                  ; DTR=1 RTS=1
        out     dx,al
        mov     dx,U_LSR                ; 读一次清掉残留状态
        in      al,dx
        mov     dx,U_RBR
        in      al,dx
        pop     dx
        pop     ax
        ret

;==============================================================================
; 参数解析
;==============================================================================

;------------------------------------------------------------------------------
; 段:偏移 → 线性地址: 入 AX=偏移 DX=段, 出 AX=线性, CF=1 超出 64KB
;------------------------------------------------------------------------------
LIN16:
        push    cx
        cmp     dx,0FFFh                ; 段 > 0FFF 时 DX*16 会丢高位
        ja      .l16_ovf
        mov     cl,4
        shl     dx,cl
        add     ax,dx                   ; 偏移 + 段基址仍须在 64KB 内
        jc      .l16_ovf
        pop     cx
        clc
        ret
.l16_ovf:
        pop     cx
        stc
        ret

;------------------------------------------------------------------------------
; 解析一个 16 位十六进制数: SI 前进, 出 AX=值, CF=1 无有效数字
;------------------------------------------------------------------------------
PARSE_HEXW:
        push    bx
        push    cx
        xor     bx,bx
        xor     cx,cx
.ph_l:
        mov     al,[si]
        call    HEXVAL
        jc      .ph_end
        cmp     cx,4
        jae     .ph_end
        shl     bx,1
        shl     bx,1
        shl     bx,1
        shl     bx,1
        or      bl,al
        inc     cx
        inc     si
        jmp     .ph_l
.ph_end:
        mov     ax,bx
        or      cx,cx
        jz      .ph_bad
        pop     cx
        pop     bx
        clc
        ret
.ph_bad:
        pop     cx
        pop     bx
        stc
        ret

;------------------------------------------------------------------------------
; 解析 [段:]偏移: 出 AX=偏移 DX=段(无冒号时为 0), CF=1 出错
;------------------------------------------------------------------------------
PARSE_ADDR:
        xor     dx,dx
        call    PARSE_HEXW
        jc      .pa_bad
        cmp     byte [si],':'
        jne     .pa_ok
        inc     si
        mov     dx,ax
        call    PARSE_HEXW
        jc      .pa_bad
.pa_ok:
        clc
        ret
.pa_bad:
        stc
        ret

;------------------------------------------------------------------------------
; 解析整条命令行的参数 → ARGV/ARGC
;   "=" 后的第一个地址存入 RUNIP/RUNCS (供 G/T/P 使用)
; 出: CF=1 语法错误
;------------------------------------------------------------------------------
PARSE:
        mov     word [ARGC],0
        mov     byte [EQFLAG],0
        mov     si,[LINEP]
.p_lp:
        call    SKIPSP
        mov     al,[si]
        or      al,al
        jz      .p_ok
        cmp     al,'='
        jne     .p_num
        mov     byte [EQFLAG],1
        inc     si
        jmp     .p_lp
.p_num:
        call    PARSE_ADDR              ; AX=偏移 DX=段
        jc      .p_bad
        cmp     byte [EQFLAG],1
        jne     .p_lin
        mov     byte [EQFLAG],2
        mov     [RUNIP],ax
        mov     [RUNCS],dx
        jmp     .p_sep
.p_lin:
        call    LIN16                   ; AX=线性地址
        jc      .p_bad
        mov     bx,[ARGC]
        cmp     bx,6
        jae     .p_bad
        shl     bx,1
        mov     [ARGV+bx],ax
        inc     word [ARGC]
.p_sep:
        call    SKIPSP
        cmp     byte [si],','
        jne     .p_lp
        inc     si
        jmp     .p_lp
.p_ok:
        clc
        ret
.p_bad:
        stc
        ret

;------------------------------------------------------------------------------
; 断点表查找: AX=线性地址, CF=0 找到
;------------------------------------------------------------------------------
FIND_BRK:
        push    bx
        push    cx
        push    si
        mov     cx,[BRKCNT]
        mov     si,BRKLIN
.fb_l:
        cmp     cx,0
        je      .fb_no
        cmp     ax,[si]
        je      .fb_yes
        add     si,2
        dec     cx
        jmp     .fb_l
.fb_yes:
        pop     si
        pop     cx
        pop     bx
        clc
        ret
.fb_no:
        pop     si
        pop     cx
        pop     bx
        stc
        ret

;------------------------------------------------------------------------------
; 撤销全部断点(恢复原字节)
;------------------------------------------------------------------------------
UNBRK_ALL:
        push    ax
        push    bx
        push    cx
        push    di
        push    si
        mov     cx,[BRKCNT]
        mov     si,BRKLIN                ; SI -> 断点地址表
        mov     di,BRKOLD                ; DI -> 原字节表
.ub_l:
        cmp     cx,0
        je      .ub_done
        mov     bx,[si]                  ; BX=断点处线性地址
        mov     al,[di]                  ; 取原字节
        mov     [bx],al                  ; 写回
        add     si,2
        inc     di
        dec     cx
        jmp     .ub_l
.ub_done:
        mov     word [BRKCNT],0
        pop     si
        pop     di
        pop     cx
        pop     bx
        pop     ax
        ret

;==============================================================================
; 寄存器显示
;------------------------------------------------------------------------------
; SI=名称串, BX=存放该寄存器的单元地址
;------------------------------------------------------------------------------
PRTNAME:
        call    PUTS
        mov     ax,[bx]
        call    PUTHEXW
        call    SP2
        ret

%macro PRFLAG 3
        test    word [R_FL],%1
        mov     si,%2
        jz      %%q
        mov     si,%3
%%q:
        call    PUTS
%endmacro

SHOW_REGS:
        call    CRLF
        mov     si,mAX
        mov     bx,R_AX
        call    PRTNAME
        mov     si,mBX
        mov     bx,R_BX
        call    PRTNAME
        mov     si,mCX
        mov     bx,R_CX
        call    PRTNAME
        mov     si,mDX
        mov     bx,R_DX
        call    PRTNAME
        mov     si,mSP
        mov     bx,IMG_SP
        call    PRTNAME
        mov     si,mBP
        mov     bx,R_BP
        call    PRTNAME
        call    CRLF
        mov     si,mSI
        mov     bx,R_SI
        call    PRTNAME
        mov     si,mDI
        mov     bx,R_DI
        call    PRTNAME
        mov     si,mDS
        mov     bx,R_DS
        call    PRTNAME
        mov     si,mES
        mov     bx,R_ES
        call    PRTNAME
        mov     si,mSS
        mov     bx,IMG_SS
        call    PRTNAME
        mov     si,mCS
        mov     bx,R_CS
        call    PRTNAME
        call    CRLF
        mov     si,mIP
        mov     bx,R_IP
        call    PRTNAME
        PRFLAG  0800h,sNV,sOV
        PRFLAG  0400h,sUP,sDN
        PRFLAG  0200h,sDI,sEI
        PRFLAG  0080h,gPL,sNG
        PRFLAG  0040h,sNZ,sZR
        PRFLAG  0010h,sNA,sAF
        PRFLAG  0004h,sPO,sPE
        PRFLAG  0001h,sNC,sCY
        call    CRLF
        ret

;==============================================================================
; 命令: ?  帮助
;==============================================================================
CMD_HELP:
        mov     si,msgHelp
        call    PUTS
        ret

;------------------------------------------------------------------------------
; 命令: 出错提示
;------------------------------------------------------------------------------
CMD_ERR:
        mov     si,msgErr
        call    PUTS
        ret

;==============================================================================
; 命令: R [寄存器 [值]]
;==============================================================================
CMD_R:
        call    SKIPSP
        mov     al,[si]
        or      al,al
        JG      z, SHOW_REGS
        call    UPPER
        mov     [HB1],al
        inc     si
        mov     al,[si]
        call    UPPER
        mov     [HB2],al
        inc     si
        ;--- 找目标单元 ---
        mov     al,[HB1]
        cmp     al,'S'
        jne     .r_tab
        mov     al,[HB2]
        cmp     al,'P'
        je      .r_sp
        cmp     al,'S'
        je      .r_ss
.r_tab:
        call    FINDREG
        JG      c, CMD_ERR
        jmp     .r_have
.r_sp:
        mov     ax,IMG_SP
        jmp     .r_have
.r_ss:
        mov     ax,IMG_SS
.r_have:
        mov     [REGTGT],ax
        ;--- 显示 "AX=1234  " ---
        mov     al,[HB1]
        call    PUTCH
        mov     al,[HB2]
        call    PUTCH
        mov     al,'='
        call    PUTCH
        mov     bx,[REGTGT]
        mov     ax,[bx]
        call    PUTHEXW
        call    SP2
        ;--- 后面还有参数则直接赋值 ---
        call    SKIPSP
        mov     al,[si]
        or      al,al
        jz      .r_ask
        call    PARSE_HEXW
        JG      c, CMD_ERR
        mov     bx,[REGTGT]
        mov     [bx],ax
        ret
.r_ask:
        mov     al,':'
        call    PUTCH
        mov     al,' '
        call    PUTCH
        call    GETLINE
        mov     si,CMDBUF
        call    SKIPSP
        cmp     byte [si],0
        je      .r_done
        call    PARSE_HEXW
        JG      c, CMD_ERR
        mov     bx,[REGTGT]
        mov     [bx],ax
.r_done:
        ret

;------------------------------------------------------------------------------
; 寄存器名 → 单元地址: 用 HB1:HB2 的两个大写字母查表, 出 AX=地址, CF=1 未找到
;------------------------------------------------------------------------------
FINDREG:
        push    si
        mov     si,REGTAB
.fr_l:
        mov     al,[cs:si]
        or      al,al
        jz      .fr_no
        cmp     al,[HB1]
        jne     .fr_n
        mov     al,[cs:si+1]
        cmp     al,[HB2]
        jne     .fr_n
        mov     ax,[cs:si+2]
        pop     si
        clc
        ret
.fr_n:
        add     si,4
        jmp     .fr_l
.fr_no:
        pop     si
        stc
        ret

;==============================================================================
; 命令: D [地址 [长度]]
;==============================================================================
CMD_D:
        call    PARSE
        JG      c, CMD_ERR
        mov     ax,[DUMPPTR]
        cmp     word [ARGC],0
        je      .d_have
        mov     ax,[ARGV]
.d_have:
        mov     bx,ax
        mov     cx,128
        cmp     word [ARGC],2
        jb      .d_len
        mov     cx,[ARGV+2]
.d_len:
        call    CRLF
.d_line:
        cmp     cx,0
        JG      z, .d_end
        mov     ax,bx
        call    PUTHEXW
        mov     al,':'
        call    PUTCH
        mov     al,' '
        call    PUTCH
        mov     bp,16
        cmp     cx,16
        jae     .d_b16
        mov     bp,cx
.d_b16:
        mov     [TMP3],bp               ; 本行字节数
        mov     di,ASCBUF
        mov     bp,16                   ; 列计数
.d_col:
        cmp     word [TMP3],0
        je      .d_nul
        dec     word [TMP3]
        mov     al,[bx]
        call    PUTHEXB
        mov     al,[bx]
        call    ASCIIFIX
        stosb
        inc     bx
        dec     cx
        jmp     .d_sp
.d_nul:
        mov     al,' '
        call    PUTCH
        mov     al,' '
        call    PUTCH
        mov     al,' '
        stosb
.d_sp:
        mov     al,' '
        call    PUTCH
        dec     bp
        jz      .d_eol
        cmp     bp,8
        jne     .d_col
        mov     al,' '
        call    PUTCH
        jmp     .d_col
.d_eol:
        mov     al,'|'
        call    PUTCH
        mov     si,ASCBUF
        mov     bp,16
.d_asc:
        mov     al,[si]
        call    PUTCH
        inc     si
        dec     bp
        jnz     .d_asc
        mov     al,'|'
        call    PUTCH
        call    CRLF
        jmp     .d_line
.d_end:
        mov     [DUMPPTR],bx
        ret

;------------------------------------------------------------------------------
; AL → 可打印字符原样返回, 否则返回 '.'
;------------------------------------------------------------------------------
ASCIIFIX:
        cmp     al,20h
        jb      .af_dot
        cmp     al,7Eh
        ja      .af_dot
        ret
.af_dot:
        mov     al,'.'
        ret

;==============================================================================
; 命令: E 地址 [字节...]
;==============================================================================
CMD_E:
        call    PARSE
        JG      c, CMD_ERR
        cmp     word [ARGC],0
        JG      z, CMD_ERR
        mov     bx,[ARGV]
        cmp     word [ARGC],1
        jne     .e_bulk
        call    CRLF
.e_l:
        mov     ax,bx
        call    PUTHEXW
        mov     al,':'
        call    PUTCH
        mov     al,' '
        call    PUTCH
        mov     al,[bx]
        call    PUTHEXB
        mov     al,' '
        call    PUTCH
.e_key:
        mov     al,[EPEND]              ; 上次写入后多读到的字符?
        mov     byte [EPEND],0
        or      al,al
        jnz     .e_disp
        call    GETCH
.e_disp:
        cmp     al,13
        je      .e_out
        cmp     al,27
        je      .e_out
        cmp     al,'.'
        je      .e_out
        cmp     al,' '
        je      .e_next
        cmp     al,'-'
        je      .e_prev
        mov     ah,al
        call    HEXVAL
        jc      .e_key
        mov     [HB1],al
        mov     al,ah
        call    PUTCH
        call    GETCH
        mov     ah,al
        call    HEXVAL
        jc      .e_out
        mov     [HB2],al
        mov     al,ah
        call    PUTCH
        mov     al,[HB1]
        shl     al,1
        shl     al,1
        shl     al,1
        shl     al,1
        or      al,[HB2]
        mov     [bx],al
        inc     bx
        call    GETCH                   ; 吃掉"12 "里的分隔空格
        cmp     al,13
        je      .e_out
        cmp     al,' '
        je      .e_pr
        mov     [EPEND],al              ; 不是空格: 留给下一字节
.e_pr:
        call    CRLF
        jmp     .e_l
.e_next:
        inc     bx
        call    CRLF
        jmp     .e_l
.e_prev:
        dec     bx
        call    CRLF
        jmp     .e_l
.e_out:
        call    CRLF
        ret
.e_bulk:
        mov     si,ARGV+2
        mov     cx,[ARGC]
        dec     cx
.e_b_l:
        mov     al,[si]
        mov     [bx],al
        inc     bx
        add     si,2
        dec     cx
        jnz     .e_b_l
        ret

;==============================================================================
; 命令: F 起始 结束 值
;==============================================================================
CMD_F:
        call    PARSE
        JG      c, CMD_ERR
        cmp     word [ARGC],3
        JG      c, CMD_ERR
        mov     bx,[ARGV]
        mov     dx,[ARGV+4]
        mov     cx,[ARGV+2]
.f_l:
        cmp     bx,cx
        ja      .f_done
        mov     [bx],dl
        inc     bx
        jnz     .f_l
.f_done:
        ret

;==============================================================================
; 命令: M 源 目的 长度
;==============================================================================
CMD_M:
        call    PARSE
        JG      c, CMD_ERR
        cmp     word [ARGC],3
        JG      c, CMD_ERR
        mov     si,[ARGV]
        mov     di,[ARGV+2]
        mov     cx,[ARGV+4]
        cmp     cx,0
        je      .m_done
        cmp     di,si
        jbe     .m_fwd
        mov     ax,si
        add     ax,cx
        cmp     di,ax
        jae     .m_fwd
        add     si,cx
        dec     si
        add     di,cx
        dec     di
.m_back:
        mov     al,[si]
        mov     [di],al
        dec     si
        dec     di
        dec     cx
        jnz     .m_back
        jmp     .m_done
.m_fwd:
        mov     al,[si]
        mov     [di],al
        inc     si
        inc     di
        dec     cx
        jnz     .m_fwd
.m_done:
        ret

;==============================================================================
; 命令: S 起始 结束 字节串(最多4字节)
;==============================================================================
CMD_S:
        call    PARSE
        JG      c, CMD_ERR
        cmp     word [ARGC],3
        JG      c, CMD_ERR
        mov     cx,[ARGC]
        sub     cx,2
        cmp     cx,4
        jbe     .s_ok
        mov     cx,4
.s_ok:
        mov     [PATLEN],cx
        mov     si,ARGV+4
        mov     di,PATBUF
.s_bld:
        mov     al,[si]
        mov     [di],al
        add     si,2
        inc     di
        dec     cx
        jnz     .s_bld
        call    CRLF
        mov     bx,[ARGV]
        mov     dx,[ARGV+2]
.s_scan:
        mov     ax,bx
        add     ax,[PATLEN]
        dec     ax
        cmp     ax,dx
        ja      .s_done
        mov     si,bx
        mov     di,PATBUF
        mov     cx,[PATLEN]
.s_cmp:
        mov     al,[si]
        cmp     al,[di]
        jne     .s_nx
        inc     si
        inc     di
        dec     cx
        jnz     .s_cmp
        mov     ax,bx
        call    PUTHEXW
        mov     al,' '
        call    PUTCH
.s_nx:
        inc     bx
        jnz     .s_scan
.s_done:
        call    CRLF
        ret

;==============================================================================
; 命令: H 值1 值2   -->  和 差
;==============================================================================
CMD_H:
        call    PARSE
        JG      c, CMD_ERR
        cmp     word [ARGC],2
        JG      c, CMD_ERR
        call    CRLF
        mov     ax,[ARGV]
        add     ax,[ARGV+2]
        call    PUTHEXW
        mov     al,' '
        call    PUTCH
        mov     ax,[ARGV]
        sub     ax,[ARGV+2]
        call    PUTHEXW
        call    CRLF
        ret

;==============================================================================
; 命令: G [=地址] [断点...]
;==============================================================================
CMD_G:
        call    PARSE
        JG      c, CMD_ERR
        cmp     byte [EQFLAG],2
        jne     .g_nostart
        mov     ax,[RUNIP]
        mov     [R_IP],ax
        mov     ax,[RUNCS]
        mov     [R_CS],ax
.g_nostart:
        and     word [R_FL],0FEFFh       ; 清 TF
        mov     word [STEPCNT],0
        mov     byte [PFLAG],0
        mov     cx,[ARGC]
        cmp     cx,4
        jbe     .g_c2
        mov     cx,4
.g_c2:
        mov     word [BRKCNT],0
        mov     si,ARGV
        mov     di,BRKLIN
        mov     bx,0
.g_loop:
        cmp     bx,cx
        jae     .g_run
        mov     ax,[si]
        mov     [di],ax
        mov     bp,bx
        mov     bx,ax
        mov     al,[bx]
        mov     [BRKOLD+bp],al
        mov     byte [bx],0CCh
        cmp     byte [bx],0CCh
        jne     .g_bad
        mov     bx,bp
        inc     word [BRKCNT]
        add     si,2
        add     di,2
        inc     bx
        jmp     .g_loop
.g_bad:
        call    UNBRK_ALL
        mov     si,msgNoBrk
        call    PUTS
        ret
.g_run:
        jmp     RESUME

;==============================================================================
; 命令: T [=地址] [步数]
;==============================================================================
CMD_T:
        call    PARSE
        JG      c, CMD_ERR
        cmp     byte [EQFLAG],2
        jne     .t_nostart
        mov     ax,[RUNIP]
        mov     [R_IP],ax
        mov     ax,[RUNCS]
        mov     [R_CS],ax
.t_nostart:
        mov     word [BRKCNT],0
        mov     word [STEPCNT],1
        mov     byte [PFLAG],0
        cmp     word [ARGC],0
        je      .t_go
        mov     ax,[ARGV]
        cmp     ax,0
        je      .t_go
        mov     [STEPCNT],ax
.t_go:
        or      word [R_FL],0100h        ; TF=1
        jmp     RESUME

;==============================================================================
; 命令: P [=地址]   单步越过 CALL/INT
;==============================================================================
CMD_P:
        call    PARSE
        JG      c, CMD_ERR
        cmp     byte [EQFLAG],2
        jne     .p_nostart
        mov     ax,[RUNIP]
        mov     [R_IP],ax
        mov     ax,[RUNCS]
        mov     [R_CS],ax
.p_nostart:
        and     word [R_FL],0FEFFh
        mov     word [BRKCNT],0
        mov     word [STEPCNT],0
        mov     byte [PFLAG],0
        mov     ax,[R_IP]
        mov     dx,[R_CS]
        call    LIN16
        jc      .p_single
        mov     bx,ax
        mov     al,[bx]
        mov     cx,0
        cmp     al,0E8h                  ; CALL NEAR
        jne     .p_c2
        mov     cx,3
        jmp     .p_set
.p_c2:
        cmp     al,9Ah                   ; CALL FAR
        jne     .p_c3
        mov     cx,5
        jmp     .p_set
.p_c3:
        cmp     al,0CDh                  ; INT n
        jne     .p_single
        mov     cx,2
.p_set:
        add     bx,cx
        mov     [BRKLIN],bx
        mov     al,[bx]
        mov     [BRKOLD],al
        mov     byte [bx],0CCh
        cmp     byte [bx],0CCh
        jne     .p_single
        mov     word [BRKCNT],1
        mov     byte [PFLAG],1
        jmp     RESUME
.p_single:
        mov     word [BRKCNT],0
        mov     word [STEPCNT],1
        or      word [R_FL],0100h
        jmp     RESUME

;==============================================================================
; 命令: L   接收 Intel HEX 文件
;==============================================================================
CMD_L:
        mov     si,msgHexGo
        call    PUTS
        mov     word [HEXSTART],0FFFFh
        mov     word [HEXEND],0
        mov     word [TMP2],0            ; 段基址
.l_line:
        call    READ_HEXLINE
        JG      c, .l_abort
        mov     si,HEXBUF
        cmp     byte [si],0
        JG      z, .l_next
        cmp     byte [si],':'
        JG      nz, .l_err
        inc     si
        call    GET2                     ; 长度
        JG      c, .l_err
        mov     cl,al
        mov     ch,al
        call    GET2                     ; 地址高
        JG      c, .l_err
        mov     dh,al
        add     ch,al
        call    GET2                     ; 地址低
        JG      c, .l_err
        mov     dl,al
        add     ch,al
        call    GET2                     ; 类型
        JG      c, .l_err
        mov     bh,al
        add     ch,al
        cmp     bh,1
        JG      z, .l_eof
        cmp     bh,0
        JG      nz, .l_other
;--- 数据记录 ---
        cmp     cl,0
        JG      z, .l_sum
.l_data:
        call    GET2
        JG      c, .l_err
        add     ch,al
        push    ax
        push    dx
        mov     bx,dx
        add     bx,[TMP2]
        mov     [bx],al
        cmp     bx,[HEXSTART]
        jae     .l_n1
        mov     [HEXSTART],bx
.l_n1:
        cmp     bx,[HEXEND]
        jbe     .l_n2
        mov     [HEXEND],bx
.l_n2:
        pop     dx
        pop     ax
        inc     dx
        dec     cl
        jnz     .l_data
        jmp     .l_sum
;--- 其它记录 ---
.l_other:
        cmp     bh,2
        JG      z, .l_seg
        cmp     bh,4
        JG      z, .l_lin
        jmp     .l_skip
.l_seg:                                  ; 扩展段地址
        call    GET2
        JG      c, .l_err
        add     ch,al
        mov     dl,al
        call    GET2
        JG      c, .l_err
        add     ch,al
        mov     dh,al
        mov     cl,4
        shl     dx,cl
        mov     [TMP2],dx
        jmp     .l_sum
.l_lin:                                  ; 扩展线性地址
        call    GET2
        JG      c, .l_err
        add     ch,al
        mov     dl,al
        call    GET2
        JG      c, .l_err
        add     ch,al
        or      dl,dl
        JG      nz, .l_err
        or      al,al
        JG      nz, .l_err
        jmp     .l_sum
.l_skip:
        cmp     cl,0
        JG      z, .l_sum
        call    GET2
        JG      c, .l_err
        add     ch,al
        dec     cl
        jmp     .l_skip
;--- 校验和 ---
.l_sum:
        call    GET2
        JG      c, .l_err
        add     ch,al
        cmp     ch,0
        JG      nz, .l_err
.l_next:
        jmp     .l_line
;--- 结束记录 ---
.l_eof:
        call    GET2
        JG      c, .l_err
        add     ch,al
        cmp     ch,0
        JG      nz, .l_err
        call    CRLF
        mov     si,msgHexOk
        call    PUTS
        mov     ax,[HEXSTART]
        call    PUTHEXW
        mov     al,'-'
        call    PUTCH
        mov     ax,[HEXEND]
        call    PUTHEXW
        call    CRLF
        mov     ax,[HEXSTART]
        cmp     ax,0FFFFh
        JG      z, .l_exit
        mov     [R_IP],ax
        mov     word [R_CS],0
.l_exit:
        ret
.l_err:
        mov     si,msgHexErr
        call    PUTS
        call    CRLF
        ret
.l_abort:
        mov     si,msgHexAb
        call    PUTS
        call    CRLF
        ret

;------------------------------------------------------------------------------
; 读一行到 HEXBUF, CF=1 表示按 ESC 中止
;------------------------------------------------------------------------------
READ_HEXLINE:
        mov     di,HEXBUF
        xor     cx,cx
.rl_l:
        call    GETCH
        cmp     al,13
        je      .rl_done
        cmp     al,10
        je      .rl_l
        cmp     al,27
        je      .rl_abort
        cmp     al,8
        je      .rl_bs
        cmp     cx,60
        jae     .rl_l
        stosb
        inc     cx
        call    PUTCH
        jmp     .rl_l
.rl_bs:
        cmp     cx,0
        je      .rl_l
        dec     cx
        dec     di
        call    BSCHAR
        jmp     .rl_l
.rl_done:
        mov     byte [di],0
        call    CRLF
        clc
        ret
.rl_abort:
        mov     byte [di],0
        call    CRLF
        stc
        ret

;------------------------------------------------------------------------------
; 从 [SI] 取两个十六进制字符 → AL, SI+=2, CF=1 错
;------------------------------------------------------------------------------
GET2:
        mov     al,[si]
        call    HEXVAL
        jc      .g2_bad
        mov     [HB1],al
        inc     si
        mov     al,[si]
        call    HEXVAL
        jc      .g2_bad
        mov     ah,al
        mov     al,[HB1]
        shl     al,1
        shl     al,1
        shl     al,1
        shl     al,1
        or      al,ah
        inc     si
        clc
        ret
.g2_bad:
        stc
        ret

;==============================================================================
; 命令: B [地址 [长度]]   接收原始二进制数据
;==============================================================================
CMD_B:
        call    PARSE
        JG      c, CMD_ERR
        mov     ax,2000h
        cmp     word [ARGC],0
        je      .b_have
        mov     ax,[ARGV]
.b_have:
        mov     [TMP3],ax
        mov     bx,ax
        xor     dx,dx
        cmp     word [ARGC],2
        jb      .b_len
        mov     dx,[ARGV+2]
.b_len:
        call    CRLF
        mov     si,msgWait
        call    PUTS
        xor     cx,cx
        xor     bp,bp
.b_l:
        call    GETCH
        mov     [bx],al
        inc     bx
        inc     cx
        cmp     bx,8000h
        jae     .b_done
        cmp     dx,0
        je      .b_mark
        cmp     cx,dx
        jae     .b_done
        jmp     .b_l
.b_mark:
        cmp     al,55h
        jne     .b_rst
        inc     bp
        cmp     bp,4
        jb      .b_l
        sub     cx,4                    ; 4 个 55H 只是结束标志, 不计入长度
        sub     bx,4
        jmp     .b_done
.b_rst:
        xor     bp,bp
        jmp     .b_l
.b_done:
        call    CRLF
        mov     si,msgRcv
        call    PUTS
        mov     ax,cx
        call    PUTHEXW
        mov     si,msgBytes
        call    PUTS
        mov     ax,[TMP3]
        call    PUTHEXW
        call    CRLF
        mov     ax,[TMP3]
        mov     [R_IP],ax
        mov     word [R_CS],0
        mov     si,msgRunTip
        call    PUTS
        ret

;==============================================================================
; 命令: I 端口   读端口
;==============================================================================
CMD_I:
        call    PARSE
        JG      c, CMD_ERR
        cmp     word [ARGC],0
        JG      z, CMD_ERR
        mov     dx,[ARGV]
        in      al,dx
        mov     [HB1],al
        call    CRLF
        mov     al,[HB1]
        call    PUTHEXB
        call    CRLF
        ret

;==============================================================================
; 命令: O 端口 值   写端口
;==============================================================================
CMD_O:
        call    PARSE
        JG      c, CMD_ERR
        cmp     word [ARGC],2
        JG      c, CMD_ERR
        mov     dx,[ARGV]
        mov     ax,[ARGV+2]
        out     dx,al
        ret

;==============================================================================
; 命令: V   硬件自检 (LED 流水灯 + 8255 数码管显示 8088)
;==============================================================================
CMD_V:
        mov     si,msgVgo
        call    PUTS
        mov     dx,P8255K               ; A、B 输出, C 输入
        mov     al,89h
        out     dx,al
        mov     cx,8
        mov     al,0FEh
.v_led:
        push    ax
        push    cx
        mov     dx,LED_PORT
        out     dx,al
        call    DELAY_S
        pop     cx
        pop     ax
        rol     al,1
        loop    .v_led
        mov     dx,LED_PORT
        xor     al,al
        out     dx,al
        mov     bp,10
.v_again:
        mov     si,SEGCODE
        mov     di,SEGSEL
        mov     cx,4
.v_disp:
        mov     al,[cs:si]
        mov     dx,P8255A
        out     dx,al
        mov     al,[cs:di]
        mov     dx,P8255B
        out     dx,al
        call    DELAY_S
        inc     si
        inc     di
        dec     cx
        jnz     .v_disp
        dec     bp
        jnz     .v_again
        mov     dx,P8255B
        mov     al,0FFh
        out     dx,al
        mov     si,msgVok
        call    PUTS
        ret

;------------------------------------------------------------------------------
; 短延时 (约 15ms @4.77MHz)
;------------------------------------------------------------------------------
DELAY_S:
        push    cx
        push    bx
        mov     bx,20
.ds1:
        mov     cx,200
.ds2:
        loop    .ds2
        dec     bx
        jnz     .ds1
        pop     bx
        pop     cx
        ret

;==============================================================================
; 数据区
;==============================================================================
REGTAB:
        db      'AX'
        dw      R_AX
        db      'BX'
        dw      R_BX
        db      'CX'
        dw      R_CX
        db      'DX'
        dw      R_DX
        db      'SI'
        dw      R_SI
        db      'DI'
        dw      R_DI
        db      'BP'
        dw      R_BP
        db      'DS'
        dw      R_DS
        db      'ES'
        dw      R_ES
        db      'CS'
        dw      R_CS
        db      'IP'
        dw      R_IP
        db      'FL'
        dw      R_FL
        db      0

SEGCODE:
        db      80h,0C0h,80h,80h        ; 8 0 8 8 (共阳段码)
SEGSEL:
        db      7Fh,0BFh,0DFh,0EFh      ; 位选, 低有效

mAX:    db      'AX=',0
mBX:    db      'BX=',0
mCX:    db      'CX=',0
mDX:    db      'DX=',0
mSP:    db      'SP=',0
mBP:    db      'BP=',0
mSI:    db      'SI=',0
mDI:    db      'DI=',0
mDS:    db      'DS=',0
mES:    db      'ES=',0
mSS:    db      'SS=',0
mCS:    db      'CS=',0
mIP:    db      'IP=',0

sNV:    db      'NV ',0
sOV:    db      'OV ',0
sUP:    db      'UP ',0
sDN:    db      'DN ',0
sDI:    db      'DI ',0
sEI:    db      'EI ',0
gPL:    db      'PL ',0
sNG:    db      'NG ',0
sNZ:    db      'NZ ',0
sZR:    db      'ZR ',0
sNA:    db      'NA ',0
sAF:    db      'AF ',0
sPO:    db      'PO ',0
sPE:    db      'PE ',0
sNC:    db      'NC ',0
sCY:    db      'CY ',0

msgBanner:
        db      13,10
        db      '================================================',13,10
        db      '  BL2000-8088 DEBUG MONITOR   V1.0',13,10
        db      '  RAM 0000-7FFF(32K)  ROM F000(64K)  UART 0100',13,10
        db      '  9600,8,N,1     输入 ? 回车 查看命令表',13,10
        db      '================================================',13,10,0

msgPrompt:
        db      13,10,'BDM>',0

msgBadCmd:
        db      13,10,'命令无法识别, 输入 ? 查看命令表',13,10,0

msgErr:
        db      13,10,'参数错误(地址须在 0000-FFFF 线性范围内)',13,10,0

msgHalt:
        db      13,10,'** 停机 ** ',0
msgBrk:
        db      '断点',13,10,0
msgStep:
        db      '单步',13,10,0
msgStepP:
        db      '单步(越过 CALL/INT)',13,10,0
msgNmi:
        db      'NMI 按键',13,10,0

msgNoBrk:
        db      13,10,'断点设置失败: 该地址不可写(可能在 ROM 中)',13,10,0

msgHexGo:
        db      13,10,'请发送 Intel HEX 文件内容(ESC 中止)...',13,10,0
msgHexOk:
        db      '装载完成, 地址范围 ',0
msgHexErr:
        db      'HEX 记录错误',0
msgHexAb:
        db      '已中止',0

msgWait:
        db      '等待接收二进制数据...',13,10,0
msgVgo:
        db      13,10,'硬件自检: LED 流水灯(D0-D7) + 8255 数码管显示  8088',13,10,0
msgVok:
        db      '自检结束, LED 全灭, 数码管清空',13,10,0
msgRcv:
        db      '接收 ',0
msgBytes:
        db      ' 字节, 起始地址 ',0
msgRunTip:
        db      '输入 G 运行',13,10,0

msgHelp:
        db      13,10
        db      '---------------- BL2000 DEBUG MONITOR 命令表 ----------------',13,10
        db      ' ?                显示本表',13,10
        db      ' R                显示全部寄存器',13,10
        db      ' R 寄存器 [值]     查看/修改寄存器, 例: R AX 1234',13,10
        db      ' D [地址 [长度]]   显示内存, 默认 128 字节',13,10
        db      ' E 地址 [字节..]   修改内存, 只给地址则逐字节交互',13,10
        db      ' F 起始 结束 值    填充内存(含结束地址)',13,10
        db      ' M 源 目的 长度    搬移内存块',13,10
        db      ' S 起始 结束 值..  搜索字节串(最多4字节)',13,10
        db      ' H 值1 值2        十六进制和/差',13,10
        db      ' G [=地址] [断点..] 运行, 最多4个断点',13,10
        db      ' T [=地址] [步数]  单步执行',13,10
        db      ' P [=地址]        单步越过 CALL/INT',13,10
        db      ' L                接收 Intel HEX 文件',13,10
        db      ' B [地址 [长度]]   接收二进制数据(无长度时连续4个55H结束)',13,10
        db      ' I 端口 / O 端口 值 读/写端口',13,10
        db      ' V                硬件自检(LED + 数码管)',13,10
        db      ' 地址可写 2000 或 01F0:0100; 运行中按 NMI 键可停机',13,10
        db      '-------------------------------------------------------------',13,10,0

;------------------------------------------------------------------------------
; 填满 ROM 剩余空间, 并在 FFFF0 放复位远跳转
;------------------------------------------------------------------------------
        times   0FFF0h-($-$$) db 0FFh
        db      0EAh,00h,00h,00h,0F0h   ; JMP FAR F000:0000
