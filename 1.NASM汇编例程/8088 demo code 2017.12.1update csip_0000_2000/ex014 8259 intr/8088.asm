section .text
    org 0x2000        ; COM文件起始地址

start:
    jmp init         ; 跳转到初始化程序

; 数据段
led_state db 0xff    ; LED初始状态(全亮)
int_mask db 0        ; 保存原始中断屏蔽字

; 中断服务程序(IR0)
isr:
    push ax          ; 保存寄存器
    push dx
    
    ; LED状态反转
    mov al, [led_state]
    not al
    mov [led_state], al
    
    ; 输出到LED端口
    mov dx, 0x800
    out dx, al
    
    ; 发送EOI命令(结束中断)
    mov dx, 0x400
    mov al, 0x20     ; OCW2: 非特殊EOI命令
    out dx, al
    
    pop dx           ; 恢复寄存器
    pop ax
    iret             ; 中断返回

; 初始化程序
init:
    cli              ; 关中断
    
    ; 设置中断向量(中断号20H)
    mov ax, 0
    mov es, ax
    mov di, 0x20 * 4 ; 中断向量表地址
    mov ax, isr      ; 设置偏移地址
    mov [es:di], ax
    mov ax, cs       ; 设置段地址
    mov [es:di+2], ax
    
    ; 初始化8259
    mov dx, 0x400    ; ICW1: 边沿触发, 级联, 需要ICW4
    mov al, 0x13     ; 00010011B
    out dx, al
    
    mov dx, 0x402    ; ICW2: 设置中断向量基值20H
    mov al, 0x20
    out dx, al
    
    mov al, 0x01     ; ICW4: 8086模式, 非缓冲, 正常EOI
    out dx, al
    
    ; 保存并设置中断屏蔽字(只允许IR0)
    mov al, 0xfe     ; 11111110B - 只开启IR0
    out dx, al
    mov [int_mask], al
    
    ; 初始LED状态
    mov dx, 0x800
    mov al, [led_state]
    out dx, al
    
    sti              ; 开中断

; 主循环(等待中断)
main_loop:
    hlt              ; 暂停CPU等待中断
    jmp main_loop

DB 55H,55H,55H,55H,55H