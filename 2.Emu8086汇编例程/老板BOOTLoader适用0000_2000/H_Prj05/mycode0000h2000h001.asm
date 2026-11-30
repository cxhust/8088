#make_bin#

; BIN is plain binary format similar to .com format, but not limited to 1 segment;
; All values between # are directives, these values are saved into a separate .binf file.
; Before loading .bin file emulator reads .binf file with the same file name.

; All directives are optional, if you don't need them, delete them.

; set loading address, .bin file will be loaded to this address:
#LOAD_SEGMENT=0500h#
#LOAD_OFFSET=0000h#

; set entry point:
#CS=0500h#	; same as loading segment
#IP=0000h#	; same as loading offset

; set segment registers
#DS=0500h#	; same as loading segment
#ES=0500h#	; same as loading segment

; set stack
#SS=0500h#	; same as loading segment
#SP=FFFEh#	; set to top of loading segment

; set general registers (optional)
#AX=0000h#
#BX=0000h#
#CX=0000h#
#DX=0000h#
#SI=0000h#
#DI=0000h#
#BP=0000h#

; 串口控制LED程序 (18.432MHz时钟)
; 硬件配置:
;   PC16550 基地址: 100H 
;   8259 PIC 端口: 400H(命令), 402H(数据)
;   LED端口: 800H (0xFF亮, 0x00灭)
;   16550中断引脚连接8259的IR1 (中断类型码21H)

ORG 2000H            ; COM文件起始地址
JMP INIT            ; 跳转到初始化程序

; 数据段
RECV_BYTE DB 0      ; 接收数据字节
LED_STATE DB 00H   ; LED初始状态(全亮)
INTR_MASK DB 0ffh     ; 保存原始中断屏蔽字

; 16550寄存器偏移地址
UART_BASE EQU 100H
RBR_THR EQU UART_BASE + 0  ; 接收/发送寄存器
IER     EQU UART_BASE + 1  ; 中断使能寄存器
IIR_FCR EQU UART_BASE + 2  ; 中断标识/FIFO控制
LCR     EQU UART_BASE + 3  ; 线路控制寄存器
MCR     EQU UART_BASE + 4  ; 调制解调器控制寄存器
LSR     EQU UART_BASE + 5  ; 线路状态寄存器
DLL     EQU UART_BASE + 0  ; 除数锁存低字节 (DLAB=1)
DLM     EQU UART_BASE + 1  ; 除数锁存高字节 (DLAB=1)

; 8259端口
PIC_CMD EQU 400H
PIC_DATA EQU 402H

; 中断服务程序(IR1)
UART_ISR PROC FAR
    PUSH AX
    PUSH DX
    
    ; 检查中断源
    MOV DX, IIR_FCR
    IN AL, DX
    TEST AL, 1        ; 检查是否有待处理中断
    JNZ ISR_EXIT      ; 无中断则退出
    
    ; 仅处理接收数据中断
    TEST AL, 4        ; 检查是否为接收中断
    JNZ ISR_EXIT      ; 不是则退出
    
    ; 读取接收到的数据
    MOV DX, RBR_THR
    IN AL, DX
    MOV [RECV_BYTE], AL
    
    ; 根据接收字符控制LED
    CMP AL, '1'       ; 接收到'1'?
    JE TURN_ON
    CMP AL, '0'       ; 接收到'0'?
    JE TURN_OFF
    JMP UPDATE_LED    ; 其他字符不改变状态
    
TURN_ON:
    MOV [LED_STATE], 055H ; 设置全亮
    JMP UPDATE_LED
    
TURN_OFF:
    MOV [LED_STATE], 00H  ; 设置全灭
    
UPDATE_LED:
    ; 更新LED状态
    MOV DX, 800H
    MOV AL, [LED_STATE]
    OUT DX, AL
    
    ; 回显接收到的字符
    MOV DX, RBR_THR
    MOV AL, [RECV_BYTE]
    OUT DX, AL
    
ISR_EXIT:
    ; 发送EOI到8259
    MOV AL, 20H
    MOV DX, PIC_CMD
    OUT DX, AL
    
    POP DX
    POP AX
    IRET
UART_ISR ENDP

; 初始化UART (波特率9600, 18.432MHz时钟)
INIT_UART:
    ; 设置波特率除数(9600 @ 18.432MHz)
    ; 除数 = 18.432MHz / (16 * 9600) = 120 (78H)
    MOV DX, LCR
    MOV AL, 80H       ; 设置DLAB=1
    OUT DX, AL
    
    MOV DX, DLL       ; 除数锁存低字节
    MOV AL, 78H       ; 120 = 78H
    OUT DX, AL
    
    MOV DX, DLM       ; 除数锁存高字节
    MOV AL, 00H       ; 高位为0
    OUT DX, AL
    
    ; 设置线路参数: 8位数据, 1停止位, 无校验
    MOV DX, LCR
    MOV AL, 03H       ; 8N1, DLAB=0
    OUT DX, AL
    
    ; 启用FIFO
    MOV DX, IIR_FCR
    MOV AL, 0C7H      ; 启用FIFO, 14字节触发点
    OUT DX, AL
    
    ; 设置调制解调器控制
    MOV DX, MCR
    MOV AL, 0BH       ; 启用OUT2(中断使能), RTS和DTR
    OUT DX, AL
    
    ; 启用接收数据中断
    MOV DX, IER
    MOV AL, 01H       ; 仅启用接收数据中断
    OUT DX, AL
    RET

; 初始化8259
INIT_PIC:
    ; 保存原始中断屏蔽字
    MOV DX, PIC_DATA
    IN AL, DX
    MOV [INTR_MASK], AL
    
    ; 初始化8259
    MOV DX, PIC_CMD
    MOV AL, 13H       ; ICW1: 边沿触发, 级联, 需要ICW4
    OUT DX, AL
    
    MOV DX, PIC_DATA
    MOV AL, 20H       ; ICW2: 中断向量基值20H
    OUT DX, AL
    
    MOV AL, 01H       ; ICW4: 8086模式, 非缓冲, 正常EOI
    OUT DX, AL
    
    ; 启用IR1中断
    MOV AL, [INTR_MASK]
    AND AL, 0FDH      ; 清除IR1屏蔽位(11111101)
    OUT DX, AL
    RET

; 初始化LED
INIT_LED:
    MOV DX, 800H
    MOV AL, [LED_STATE] ; 初始状态(全亮)
    OUT DX, AL
    RET
  
  
; 精确1秒延时子程序
; 输入: 无
; 输出: 无
; 使用寄存器: CX, DX
DELAY_1S PROC
    PUSH CX
    PUSH DX
    
    ; 使用EMU8086的精确延时方法
    MOV CX, 05H      ; 外层循环次数 (调整此值可改变总延时)
DELAY_OUTER:
    MOV DX, 4FFFH    ; 内层循环计数器
    
    ; 精确计时循环 (约0.066秒)
DELAY_INNER:
    NOP              ; 1周期
    NOP              ; 1周期
    NOP              ; 1周期
    DEC DX           ; 1周期
    JNZ DELAY_INNER  ; 4周期(跳转)/3周期(不跳)
    
    LOOP DELAY_OUTER ; 17/5周期
    
    ; 微调延时 (约0.01秒)
    MOV CX, 0FFH
MICRO_DELAY:
    NOP
    NOP
    LOOP MICRO_DELAY
    
    POP DX
    POP CX
    RET
DELAY_1S ENDP
    
    
; 发送单个字符
; 输入: AL = 要发送的字符
SEND_CHAR:
    PUSH DX
    PUSH AX
    
    ; 保存字符
    MOV AH, AL
    
SEND_WAIT:
    ; 检查发送保持寄存器是否为空
    MOV DX, LSR
    IN AL, DX
    TEST AL, 20H      ; 检查THRE位(bit5)
    JZ SEND_WAIT      ; 不为空则等待
    
    ; 发送字符
    MOV DX, RBR_THR
    MOV AL, AH
    OUT DX, AL
    
    POP AX
    POP DX
    RET
 ; 发送字符串
; 输入: DS:SI = 字符串地址(以0结尾)
SEND_STRING:
    PUSH SI
    PUSH AX
    
SEND_LOOP:
    LODSB             ; 从[DS:SI]加载字符到AL, SI++
    OR AL, AL         ; 检查是否结束(AL=0)
    JZ SEND_DONE      ; 是则结束
    
    CALL SEND_CHAR    ; 发送当前字符
    JMP SEND_LOOP     ; 继续发送
    
SEND_DONE:
    POP AX
    POP SI
    RET   
    
    
  
; 主初始化程序
INIT:
    CLI               ; 关中断      
    ;MOV AX,01F0H
    MOV AX,CS      
    MOV SS,AX
    MOV DS,AX
    NOP
    
    ; 设置中断向量(21H号中断)
    XOR AX, AX
    MOV ES, AX
    MOV DI, 21H * 4    ; 中断向量表地址
    MOV AX, OFFSET UART_ISR
    CLD
    STOSW             ; 设置偏移地址
    MOV AX, CS
    STOSW             ; 设置段地址
    
    ; 初始化UART
    CALL INIT_UART
    
    ; 初始化8259
   ; CALL INIT_PIC
    
    ; 初始化LED
    CALL INIT_LED
    
    STI               ; 开中断

; 主循环(等待中断)
MAIN_LOOP:
    ;HLT               ; 等待中断
     ; 点亮LED
    MOV DX, 800H
    MOV AL, 0FFh
    OUT DX, AL
    
    
    ; 发送字符串
    MOV SI, OFFSET MESSAGE
    CALL SEND_STRING
    
    
    CALL DELAY_1S     ; 延时1秒
    
    ; 熄灭LED
    MOV AL,00H
    OUT DX, AL
    
    CALL DELAY_1S     ; 延时1秒                                               
                                                  
    JMP MAIN_LOOP                 
    
    
    
    
    MESSAGE DB 'Hello World!     ',13,10, 0  ; 要发送的字符串 (以0结尾)
    
    DB   55H,55H,55H,55H,55H

END INIT             ; 程序结束点


HLT           ; halt!


