.MODEL TINY
.8086

.code
ORG 100h        ; COM 程序入口偏移

extrn _main:proc

start:
    ; 手动设置堆栈（Tiny 模式要求）
     mov ax, cs
     mov ss, ax
     mov sp, 05fffh
     ;add ax,0100h
     mov ax,01f0h   ;适应老板BootLoader的修改，主要修改DS寄存器的初始地址位01F0H
     mov ds,ax
    ; 调用 C 主函数
    call near ptr _main
    
    ; 退出到 DOS（使用 AL 中的返回码）
    mov ah, 4Ch  ; DOS 功能：程序退出
    int 21h

.data

public __acrtused
    __acrtused = 9876h

.stack

END start       ; 指定入口点为 start