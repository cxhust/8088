;-------------------------------------------------------------------------------------------
;2017.9.15
;用nasm重新写原来的代码
;推出配套的《在做中学微机原理》课程，与所销售的硬件相配套
;从第一行程序开教，一步一步带你走入神秘的8086世界。
;
;例程001
;ex1.asm                     =example_1
;8088启动,点亮系统板上的LED
;重点在于正确使用程序编辑环境，nasm汇编方法，EEprom的烧写方法
;
;ex001----用下载到RAM中的程序，点亮系统板上的LED
;8088.asm是汇编源程序
;8088.bin是编译生成的可下载执行的最终代码
;
;编译很简单，双击make即可自动完成
;
;Notepad++是我计算机上Notepad++的快捷方式
;---------------------------------------------------------------------------------------------
led_port   equ   800h
;---------------------------------------------------------------------------------------------
CS_IC4         equ    400h      ;LCD 2004 io address
LCD_CMD_WR     equ    400h
LCD_DATA_WR    equ    401H
;---------------------------------------------------------------------------------------------

  org  2000h      ;程序将由监控bios下载到内存RAM的地址（0000:2000）
start:
      ;------------------------------------------------------
	  ;init part 
	  ;------------------------------------------------------
	  mov ax,0
	  mov ds,ax
	  mov ss,ax
	  mov sp,1fffh
	  
	  call lcd_init
	  ;call lcd_init
	  ;call lcd_init
	  mov dx,LCD_CMD_WR
      MOV AL,0cH  
      OUT DX,AL
	  
	  call DELAY
	  call DELAY
	  
	  mov si,str001
	  call wrstr
	  
	  call DELAY
	  mov dx,LCD_CMD_WR
      MOV AL,0cH  
      OUT DX,AL
	  
	  call DELAY
	  call DELAY
	  ; ;-------------------------------------------------------
	  mov dx,LCD_CMD_WR   ;set 2nd row
	  mov al,0c0h
	  out dx,al
	  
	  mov si,str002
	  call wrstr
	  ; ;-------------------------------------------------------
	  mov dx,LCD_CMD_WR   ;set 3 row
	  mov al,94h
	  out dx,al
	  
	  mov si,str003
	  call wrstr
	  ; ;-------------------------------------------------------
	  mov dx,LCD_CMD_WR   ;set 4row
	  mov al,0d4h
	  out dx,al
	  
	  mov si,str004
	  call wrstr
	  
	  mov dx,LCD_CMD_WR
      MOV AL,0cH  
      OUT DX,AL
	  
	  call DELAY
	  call DELAY
	  
	  
st001:	  
      nop
	  ;-----------------------------------------------------
	  ;点亮系统板上的LED
	  ;-----------------------------------------------------
	  ;MOV DX,800H   ;800H是板子上8个LED的端口地址号
	  mov dx,led_port
      MOV AL,0aaH   ;一亮一灭间隔点亮
      OUT DX,AL
	  
	  call DELAY
	  
	  ;MOV DX,800H   ;800H是板子上8个LED的端口地址号
	  mov dx,led_port
      MOV AL,00H   ;一亮一灭间隔点亮
      OUT DX,AL
	  
	  call DELAY
	  
	  ;call lcd_init
	  ;mov al,01010101b
	  ;mov al,0f0h;
      ;out 25H,al
	  ;hlt
	  jmp st001
	  jmp start
	 
;------------------------------------------------------------	 
;	  DELAY  PROC NEAR   
;------------------------------------------------------------

; DELAY PROC NEAR
; DL1:
   ; MOV CX,0
   ; LOOP $
   ; DEC DX
   ; JNZ DL1
   ; RET
; DELAY ENDP
 ; 尤其是这个LOOP $指令
; 汇编语言中$表示当前语句的地址。
; loop $就是一直在这一句循环至CX=0

; 由于CX初值0，执行一次loop之后减一变成65535（全一16位B）
; 最小值减一会变成最大值（编程基础知识）
; 故由loop、cx完成延时。（一般8086loop2801次为10ms）

; dx为外循环，控制以上延时的调用次数，达到一个长延时。

; ret 返回

;------------------------------------------------------------------
;delay 1ms
;------------------------------------------------------------------




;------------------------------------------------------------------
;delay 5ms
;------------------------------------------------------------------




;-------------------------------------------------------------------
;delay
;-------------------------------------------------------------------

    ;push
DELAY:
    PUSH CX
    PUSH BX
    NOP
    NOP   
    mov bx,10
 del1:
    mov cx,5882
 del2:
    loop del2
    dec bx
    jnz del1
    ;pop cx
    ;pop bx  

    POP BX
    POP CX
    
    RET
	
;---------------------------------------------------------
;lcd init
;---------------------------------------------------------
; //液晶初始化：
; void LCDInit(void)
; {
    ; /* 液晶1602初始化 */
    ; WriteCommand(0x38);
    ; Delay(5);
    ; WriteCommand(0x38);     //显示模式设置
    ; WriteCommand(0x08);     //关闭显示
    ; WriteCommand(0x01);     //清屏
    ; WriteCommand(0x06);     //设置光标移动方向为向右（即每写一个字符光标自动右移一位），显示字符时字符不移动
    ; WriteCommand(0x0C);     //开启显示，光标不显示，不闪烁
    ; Delay(20);              //延时,保证显示更稳定
; }
lcd_init:
      push dx
	  push ax
	  
	  mov dx,LCD_CMD_WR
      MOV AL,38H  
      OUT DX,AL
	  
	  call DELAY
	  
	  mov dx,LCD_CMD_WR
      MOV AL,38H  
      OUT DX,AL
	  
	  mov dx,LCD_CMD_WR
      MOV AL,08H  
      OUT DX,AL
	  
	  mov dx,LCD_CMD_WR
      MOV AL,01H  
      OUT DX,AL
	  
	  mov dx,LCD_CMD_WR
      MOV AL,06H  
      OUT DX,AL
	  
	  mov dx,LCD_CMD_WR
      MOV AL,0cH  
      OUT DX,AL
	  
	  call DELAY
	  call DELAY
	  call DELAY
	  
	  mov dx,LCD_CMD_WR   ;set 1st row
	  mov al,80h
	  out dx,al
	  ;disp A test
	  ; call DELAY
	  ; mov dx,LCD_DATA_WR
	  ; mov al,'A'
	  ; out dx,al
	  
	  ; call  DELAY
	  
	  ; mov dx,LCD_DATA_WR
	  ; mov al,'b'
	  ; out dx,al
	  
	  ; call DELAY
	  
	  ; mov dx,LCD_DATA_WR
	  ; mov al,'c'
	  ; out dx,al
	  
	  ; call DELAY
	  
	  ; mov dx,LCD_DATA_WR
	  ; mov al,'e'
	  ; out dx,al
	  
	  ; call DELAY
	  
	  pop ax
	  pop dx
	  
     ret	
   ;----------------------------------------------------------------------------
   ;lcd disp  string
   ;----------------------------------------------------------------------------
    wrstr:
	wrstr_loop:
	      nop
	      call DELAY
		  mov dx,LCD_DATA_WR
	      mov al,[si]
	      cmp al,0
		  je exit_str
		  out dx,al
		  inc si
		  jmp wrstr_loop
    exit_str:
		  nop
	      ret
   str001  db  'Are you a Geek?',0
   str002  db  'Yes,Sure!!!',0
   str003  db  'For what?',0
   str004  db  'En~,Just for Fun!!!',0
   
   db 55h,55h,55h,55h,55h,55h  ;程序结束标志，监控bios程序，收到后自动跳转到内存0000:2000处执行
;----------------------------------------------------------------------------------------------


