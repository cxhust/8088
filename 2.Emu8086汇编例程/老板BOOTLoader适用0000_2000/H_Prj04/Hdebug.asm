
; You may customize this and other start-up templates; 
; The location of this template is c:\emu8086\inc\0_com_template.txt

ORG 100H        ; COM文件起始地址

START:
    MOV DX, 800H    ; LED端口地址

BLINK_LOOP:
    MOV AL, 055H    ; 设置全亮信号
    OUT DX, AL      ; 点亮LED
    CALL DELAY      ; 调用延时

    MOV AL, 00H     ; 设置全灭信号
    OUT DX, AL      ; 熄灭LED
    CALL DELAY      ; 调用延时
    
    JMP BLINK_LOOP  ; 无限循环

; 延时子程序 (约1秒)
DELAY PROC
    PUSH CX
    PUSH DX
    MOV CX, 01H      ; 外层循环次数
DELAY_OUTER:
    MOV DX, 0FFFFH  ; 内层循环计数器
DELAY_INNER:
    DEC DX
    JNZ DELAY_INNER
    LOOP DELAY_OUTER
    POP DX
    POP CX
    RET
DELAY ENDP 

DB  55H,55H,55H,55H,55H    ;8088单板机BootLoader结束标志

END START       ; 程序结束


