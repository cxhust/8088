; 串口查询接收"rboot"后发送内存数据程序
; 硬件配置:
;   PC16550 基地址: 100H
;   时钟频率: 18.432MHz
;   波特率: 9600 bps
;   数据源: FFFF:0000H 开始的16字节内存

ORG 100H
JMP START

; 数据段
TARGET_STR DB 'rboot', 0    ; 目标匹配字符串
RECV_BUFFER DB 5 DUP(0)     ; 接收缓冲区(5字节)
RECV_INDEX DW 0             ; 接收缓冲区索引

WAIT_MSG DB 'Waiting for "rboot"...', 0Dh, 0Ah, 0
SENDING_MSG DB 'Sending 16 bytes from FFFF:0000...', 0Dh, 0Ah, 0
DONE_MSG DB 'Transfer complete!', 0Dh, 0Ah, 0
MATCH_MSG DB 'String matched!', 0Dh, 0Ah, 0

; 16550寄存器偏移地址
UART_BASE EQU 100H
RBR_THR EQU UART_BASE + 0  ; 接收/发送寄存器
LSR     EQU UART_BASE + 5  ; 线路状态寄存器
LCR     EQU UART_BASE + 3  ; 线路控制寄存器
DLL     EQU UART_BASE + 0  ; 除数锁存低字节 (DLAB=1)
DLM     EQU UART_BASE + 1  ; 除数锁存高字节 (DLAB=1)

; 初始化UART (波特率9600, 18.432MHz时钟)
INIT_UART:
    ; 设置波特率除数(9600 @ 18.432MHz)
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
    
    ; 禁用中断
    MOV DX, UART_BASE + 1 ; IER
    MOV AL, 00H
    OUT DX, AL
    RET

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

; 接收单个字符
; 输出: AL = 接收到的字符
RECV_CHAR:
    PUSH DX
    
RECV_WAIT:
    ; 检查接收数据就绪
    MOV DX, LSR
    IN AL, DX
    TEST AL, 01H      ; 检查DR位(bit0)
    JZ RECV_WAIT      ; 无数据则等待
    
    ; 读取字符
    MOV DX, RBR_THR
    IN AL, DX
    
    POP DX
    RET

; 发送字符串
; 输入: DS:SI = 字符串地址(以0结尾)
SEND_STRING:
    PUSH SI
    PUSH AX
    
SEND_STR_LOOP:
    LODSB             ; 从[DS:SI]加载字符到AL, SI++
    OR AL, AL         ; 检查是否结束(AL=0)
    JZ SEND_STR_DONE  ; 是则结束
    
    CALL SEND_CHAR    ; 发送当前字符
    JMP SEND_STR_LOOP ; 继续发送
    
SEND_STR_DONE:
    POP AX
    POP SI
    RET

; 发送内存块
; 输入: ES:BX = 数据起始地址
;       CX = 数据长度(字节数)
SEND_MEMORY:
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    
    ; 发送状态消息
    MOV SI, OFFSET SENDING_MSG
    CALL SEND_STRING
    
    ; 设置计数器
    MOV CX, 16
    
SEND_MEM_LOOP:
    ; 读取内存字节
    MOV AL, ES:[BX]
    
    ; 发送字节
    CALL SEND_CHAR
    
    ; 更新指针和计数器
    INC BX
    LOOP SEND_MEM_LOOP
    
    ; 发送完成消息
    MOV SI, OFFSET DONE_MSG
    CALL SEND_STRING
    
    POP DX
    POP CX
    POP BX
    POP AX
    RET

; 检查接收缓冲区是否匹配目标字符串
; 输出: ZF=1 匹配, ZF=0 不匹配
CHECK_MATCH:
    PUSH SI
    PUSH DI
    PUSH CX
    
    LEA SI, TARGET_STR  ; 目标字符串地址
    LEA DI, RECV_BUFFER ; 接收缓冲区地址
    MOV CX, 5           ; 比较长度
    
    REPE CMPSB          ; 逐个字节比较
    
    POP CX
    POP DI
    POP SI
    RET                 ; ZF=1表示匹配

; 主程序
START:
    ; 初始化UART
    CALL INIT_UART
    
    ; 显示等待消息
    MOV SI, OFFSET WAIT_MSG
    CALL SEND_STRING
    
    ; 初始化接收缓冲区
    MOV WORD PTR [RECV_INDEX], 0
    
    ; 主循环等待匹配字符串
MAIN_LOOP:
    ; 接收一个字符
    CALL RECV_CHAR
    
    ; 将字符存入缓冲区
    MOV BX, [RECV_INDEX]
    MOV [RECV_BUFFER + BX], AL
    
    ; 显示接收到的字符(可选)
    ; CALL SEND_CHAR
    
    ; 更新索引并检查是否填满缓冲区
    INC BX
    CMP BX, 5
    JNE SAVE_INDEX
    
    ; 缓冲区已满，检查匹配
    CALL CHECK_MATCH
    JNE NO_MATCH
    
    ; 匹配成功
    MOV SI, OFFSET MATCH_MSG
    CALL SEND_STRING
    
    ; 发送内存数据
    MOV AX, 0FFFFH     ; 设置段地址FFFFH
    MOV ES, AX
    MOV BX, 0000H      ; 设置偏移地址0000H
    
    CALL SEND_MEMORY   ; 发送16字节数据
    
    ; 程序结束
    ;MOV AH, 4CH
    ;INT 21H
    JMP MAIN_LOOP      ; 继续循环
    
NO_MATCH:
    ; 不匹配时移动缓冲区(丢弃最旧字符)
    MOV AL, [RECV_BUFFER + 1]
    MOV [RECV_BUFFER], AL
    MOV AL, [RECV_BUFFER + 2]
    MOV [RECV_BUFFER + 1], AL
    MOV AL, [RECV_BUFFER + 3]
    MOV [RECV_BUFFER + 2], AL
    MOV AL, [RECV_BUFFER + 4]
    MOV [RECV_BUFFER + 3], AL
    MOV BX, 4          ; 保留最后4个字符
    
SAVE_INDEX:
    MOV [RECV_INDEX], BX
    JMP MAIN_LOOP      ; 继续循环
                                             
  DB 55h,55H,55H,55H,55H                                           
                                             
                                             
END START


