.MODEL TINY
.8086

.code
ORG 100h        ; COM 程序入口偏移
 PUBLIC _nmi_handler     ; 导出符号供C使用
 extrn _main:proc
 extrn _display_intr:proc

start:
    ; 手动设置堆栈（Tiny 模式要求）
     ;mov ax, cs
     mov ax,01f0h
     mov ss, ax
     mov sp, 05fffh
     ;add ax,0100h
     mov ds,ax
     mov es,ax
    ; 调用 C 主函数
    call near ptr _main
    ; 退出到 DOS（使用 AL 中的返回码）
    mov ah, 4Ch  ; DOS 功能：程序退出
    int 21h

_nmi_handler PROC NEAR
    push ax                 ; 保存寄存器
    inc _nmi_count          ; nmi_count++ (C变量)
    pop ax                  ; 恢复寄存器
    call near ptr _display_intr
    iret                    ; 中断返回
_nmi_handler ENDP

.data

EXTERN _nmi_count:WORD  ; 声明外部C变量

public __acrtused
    __acrtused = 9876h

.stack

END start       ; 指定入口点为 start