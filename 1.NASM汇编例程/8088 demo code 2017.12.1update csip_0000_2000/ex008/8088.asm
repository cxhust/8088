;--------------------------------------------------------------------------------------------
;2017.9.24
;编写串口输出数据字符串的程序
;将系统的寄存器内容以16进制形式输出
;-------------------------------------------------------------------------------------------
;长按学习板上的K4，会在串口上打印出   key0 event happen!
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
led_port      equ   800h

led_port_2    equ   400h

_8255_port3   equ   203h
_8255_porta   equ   200h
_8255_portb   equ   201h
_8255_portc   equ   202h

;---------------------------------------------------------------------------------------------

%macro bit7_1  0
      push ax
      mov al,[dat_595]
      OR al,10000000b
	  mov [dat_595],al
	  mov dx,led_port_2
      ;MOV AL,0f0H   ;一亮一灭间隔点亮
	  mov al,[dat_595]
      OUT DX,AL
	  pop ax
%endmacro

%macro bit7_0  0
      push ax
      mov al,[dat_595]
      and al,01111111b
	  mov [dat_595],al
	  mov dx,led_port_2
      ;MOV AL,0f0H   ;一亮一灭间隔点亮
	  mov al,[dat_595]
      OUT DX,AL
	  pop ax
%endmacro

%macro bit6_1  0
      push ax
      mov al,[dat_595]
      OR al,01000000b
	  mov [dat_595],al
	  mov dx,led_port_2
      ;MOV AL,0f0H   ;一亮一灭间隔点亮
	  mov al,[dat_595]
      OUT DX,AL
	  pop ax
%endmacro

%macro bit6_0  0
      push ax
      mov al,[dat_595]
      and al,10111111b
	  mov [dat_595],al
	  mov dx,led_port_2
      ;MOV AL,0f0H   ;一亮一灭间隔点亮
	  mov al,[dat_595]
      OUT DX,AL
	  pop ax
%endmacro


%macro bit5_1  0
      push ax
      mov al,[dat_595]
      OR al,00100000b
	  mov [dat_595],al
	  mov dx,led_port_2
      ;MOV AL,0f0H   ;一亮一灭间隔点亮
	  mov al,[dat_595]
      OUT DX,AL
	  pop ax
%endmacro

%macro bit5_0  0
      push ax
      mov al,[dat_595]
      and al,11011111b
	  mov [dat_595],al
	  mov dx,led_port_2
      ;MOV AL,0f0H   ;一亮一灭间隔点亮
	  mov al,[dat_595]
      OUT DX,AL
	  pop ax
%endmacro


%macro bit4_1  0
      push ax
      mov al,[dat_595]
      OR al,00010000b
	  mov [dat_595],al
	  mov dx,led_port_2
      ;MOV AL,0f0H   ;一亮一灭间隔点亮
	  mov al,[dat_595]
      OUT DX,AL
	  pop ax
%endmacro

%macro bit4_0  0
      push ax
      mov al,[dat_595]
      and al,11101111b
	  mov [dat_595],al
	  mov dx,led_port_2
      ;MOV AL,0f0H   ;一亮一灭间隔点亮
	  mov al,[dat_595]
      OUT DX,AL
	  pop ax
%endmacro
;---------------------------------------------------
;74hc595   PIN    define
;---------------------------------------------------
; %define  OEL_1     bit7_1    ;pin10   595
; %define  OEL_0     bit7_0
; %define  STCP_1    bit6_1    ;pin12   595
; %define  STCP_0    bit6_0
; %define  SHCP_1    bit5_1    ;pin12   595
; %define  SHCP_0    bit5_0
; %define  DI595     bit4_1    ;pin12   595
; %define  DI595     bit4_0

%define  OEL_1     bit6_1    ;pin10   595
%define  OEL_0     bit6_0
%define  STCP_1    bit7_1    ;pin12   595
%define  STCP_0    bit7_0
%define  SHCP_1    bit4_1    ;pin12   595
%define  SHCP_0    bit4_0
%define  DI595_1     bit5_1    ;pin12   595
%define  DI595_0     bit5_0
;----------------------------------------------------


  org  2000h      ;程序将由监控bios下载到内存RAM的地址（0000:2000）
start:
      ;------------------------------------------------------
	  ;init part 
	  ;------------------------------------------------------
	  mov ax,0
	  mov ds,ax
	  mov ss,ax
	  mov sp,7fffh
	  ;---------------------------------------------------------
	  ;8255 init
	  ;---------------------------------------------------------
	  call _8255_init
	  
	  ;mov al,[LED_CODE]
	  ;mov dx,_8255_porta
	  ;out dx,al
	  
	  ;mov al,0feh
	  ;mov dx,_8255_portb
	  ;out dx,al
	  
	  
	  
st001:	  
      nop
	  ; mov ax,offset start
	  ; mov bx,seg start
	  nop
	  
	  call nmi_init
	  call _8255_disp
	  call _8255_key
	  ;---------------------------------------
	  ;output sp register
	  ;---------------------------------------
	  mov ax,sp
	  mov [x100],ax
	  call data_out
	  
	  call reg_out
	  
	  ;-----------------------------------------------------
	  ;点亮系统板上的LED
	  ;-----------------------------------------------------
	  ;MOV DX,800H   ;800H是板子上8个LED的端口地址号
	  mov dx,led_port
      MOV AL,0aaH   ;一亮一灭间隔点亮
      OUT DX,AL
	  
	  ;mov dx,led_port_2
      ;MOV AL,0f0H   ;一亮一灭间隔点亮
      ;OUT DX,AL
	  
	  ; bit7_1 
	  ; call DELAY
	  ; bit7_0
	  ; call DELAY
	  ; bit7_1 
	  ; call DELAY
	  ; bit7_0
	  ; call DELAY
	  
	  ;bit7_1 
	  ;---------------------------------
	  ;OLE pin test
	  ;---------------------------------
	  OEL_1
	  call DELAY
	  ;bit7_0
	  OEL_0
	  call DELAY
	  ;bit7_1 
	  OEL_1
	  call DELAY
	  ;bit7_0
	  OEL_0
	  call DELAY
	  ;-----------------------------------
	  ;STCP  pin  test
	  ;-----------------------------------
	  STCP_1
	  call DELAY
	  ;bit7_0
	  STCP_0
	  call DELAY
	  ;bit7_1 
	  STCP_1
	  call DELAY
	  ;bit7_0
	  STCP_0
	  call DELAY
	  
	  ;-----------------------------------
	  ;SHCP  pin  test
	  ;-----------------------------------
	  SHCP_1
	  call DELAY
	  ;bit7_0
	  SHCP_0
	  call DELAY
	  ;bit7_1 
	  SHCP_1
	  call DELAY
	  ;bit7_0
	  SHCP_0
	  call DELAY
	  
	  ;-----------------------------------
	  ;DI595 pin  test
	  ;-----------------------------------
	  DI595_1
	  call DELAY
	  ;bit7_0
	  DI595_0
	  call DELAY
	  ;bit7_1 
	  DI595_1
	  call DELAY
	  ;bit7_0
	  DI595_0
	  call DELAY
	  
	  
	  ; bit6_1 
	  ; call DELAY
	  ; bit6_0
	  ; call DELAY
	  ; bit6_1 
	  ; call DELAY
	  ; bit6_0
	  ; call DELAY
	  
	  
	  
	  
	  
	  ;MOV DX,800H   ;800H是板子上8个LED的端口地址号
	  mov dx,led_port
      MOV AL,00H   ;一亮一灭间隔点亮
      OUT DX,AL
	  
	  call DELAY
	  
	  mov ah,'$'
	  call SEND
	  
	 ; lea di,STR1   ;nasm编译器不认
	  mov di, STR1
	  CALL STR_OUT
	  
	  mov di, STR3
	  CALL STR_OUT
	  
	  ;mov al,01010101b
	  ;mov al,0f0h;
      ;out 25H,al
	  ;hlt
	  jmp st001
	  jmp start
	 
;------------------------------------------------------------	 
;	  DELAY  PROC NEAR   
;------------------------------------------------------------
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
	
	
;-------------------------------------------
;pc16550  uart  send by AH
;-------------------------------------------

LSTAT     EQU 1F5H
DAT_165   EQU 1F0H

SEND:   ;   PROC  NEAR
    push dx
	push ax
    
	MOV DX,LSTAT
WAITx:
    IN AL,DX
    TEST AL,20H
    JZ  WAITx  
    
    MOV AL,AH
    MOV DX,DAT_165
    OUT DX,AL
	
	pop ax
	pop dx
    RET
;SEND  ENDP   

;-------------------------------------------
;串口打印字符串
;-------------------------------------------

STR_OUT :;   PROC  NEAR
        nop; LEA DI,STR1
		push ax
		push di
STR_LOOP:
         ;MOV AH,BYTE PTR [DI]
		 mov ah,byte [di]
         CMP AH,'$'
         JZ STR_EXIT
         CALL SEND
         INC DI
         JMP STR_LOOP

STR_EXIT: NOP  
         pop di
         pop ax		 
          RET
		  
;-----------------------------
;8255 init
;-----------------------------
_8255_init:
       ;mov dx,203h
	   mov dx, _8255_port3
       ;mov al,80h
       mov al,89h;port a,b  as output  port c as input
       out dx,al  
	   ret
	   
_8255_disp:
      ;bit 0
	  mov al,[LED_CODE]
	  mov dx,_8255_porta
	  out dx,al
	  
	  ;mov al,0feh
	  mov al, 011111110b
	  mov dx,_8255_portb
	  out dx,al
	  call DELAY
	   ;bit 1
	  mov al,[LED_CODE+1]
	  mov dx,_8255_porta
	  out dx,al
	  
	  ;mov al,0feh
	  mov al, 011111101b
	  mov dx,_8255_portb
	  out dx,al
	  call DELAY
	  
	   ;bit 2
	  mov al,[LED_CODE+2]
	  mov dx,_8255_porta
	  out dx,al
	  
	  ;mov al,0feh
	  mov al, 011111011b
	  mov dx,_8255_portb
	  out dx,al
	  call DELAY
	  
	    ;bit 3
	  mov al,[LED_CODE+3]
	  mov dx,_8255_porta
	  out dx,al
	  
	  ;mov al,0feh
	  mov al, 011110111b
	  mov dx,_8255_portb
	  out dx,al
	  call DELAY
	  
	  ;bit 4
	  mov al,[LED_CODE+4]
	  mov dx,_8255_porta
	  out dx,al
	  
	  ;mov al,0feh
	  mov al, 011101111b
	  mov dx,_8255_portb
	  out dx,al
	  call DELAY
	  
	  ;bit 5
	  mov al,[LED_CODE+5]
	  mov dx,_8255_porta
	  out dx,al
	  
	  ;mov al,0feh
	  mov al, 011011111b
	  mov dx,_8255_portb
	  out dx,al
	  call DELAY
	  
	  ;bit 6
	  mov al,[LED_CODE+6]
	  mov dx,_8255_porta
	  out dx,al
	  
	  ;mov al,0feh
	  mov al, 010111111b
	  mov dx,_8255_portb
	  out dx,al
	  call DELAY
	  
	  ;bit 7
	  mov al,[LED_CODE+7]
	  mov dx,_8255_porta
	  out dx,al
	  
	  ;mov al,0feh
	  mov al, 001111111b
	  mov dx,_8255_portb
	  out dx,al
	  call DELAY
	  ret
	  
	  ;------------------------------------------
	  ;8255 key
	  ;------------------------------------------
  _8255_key:     
       MOV DX,202H
       IN AL,DX
       TEST AL,01H
       JNZ NO_KEY
       ;INC KEY_CNT
	   mov di, STR4
	   CALL STR_OUT
       NO_KEY:
	       NOP
	   ret
	   
	   ;---------------------------------------------
	   ;NMI  init
	   ;---------------------------------------------
	   nmi_init:
	            push es
	            xor ax,ax
				mov es,ax
				mov al,02h
				xor ah,ah
				shl ax,1
				shl ax,1
				mov si,ax
				mov ax,nmi_isr
				mov [es:si],ax
				inc si
				inc si
				mov bx,cs
				mov [es:si],bx
				pop es
	            nop
	            ret
	   ;---------------------------------------------
       ;NMI  ISR
       ;---------------------------------------------
       nmi_isr:
	          push di
              nop 
			  mov di, STR5
	          CALL STR_OUT
			  pop di
              iret
			  
	  ;-----------------------------------------------
	  ;data_out
	  ;-----------------------------------------------
	  data_out:
	         push di
			 push ax
	         nop
			 ;--------------------------------------
			 ;bit0
			 mov ax,000fh
			 and ax,[x100]
			 cmp al,9
			 ja  p001
			 add al,'0'
			 jmp p002
	      p001:
		     add al,37H
		  p002:nop
			 mov [temp1],al
			 ;bit1
			 mov ax,00f0h
			 and ax,[x100]
			 shr ax,4
			 ;add al,30h
			 cmp al,9
			 ja  p003
			 add al,'0'
			 jmp p004
	      p003:
		     add al,37H
		  p004:nop
			; mov [temp1],al
			 mov [temp2],al
			 ;bit2
			 mov ax,0f00h
			 and ax,[x100]
			 shr ax,8
			 ;add al,30h
			 cmp al,9
			 ja  p005
			 add al,'0'
			 jmp p006
	      p005:
		     add al,37H
		  p006:nop
			 ;mov [temp1],al
			 mov [temp3],al
			  ;bit3
			 mov ax,0f000h
			 and ax,[x100]
			 shr ax,12
			; add al,30h
			 cmp al,9
			 ja  p007
			 add al,'0'
			 jmp p008
	      p007:
		     add al,37H
		  p008:nop
			 ;mov [temp1],al
			 mov [temp4],al
			 ;--------------------------------------
			 ; mov al,[temp1]
			 ; mov [temp+8],al
			 ; mov al,[temp2]
			 ; mov [temp+7],al
			 ; mov al,[temp3]
			 ; mov [temp+6],al
			 ; mov al,[temp4]
			 ; mov [temp+5],al
			 ;--------------------------------------
			 ; mov di,temp
			 ; call STR_OUT
			 pop ax
			 pop  di
			 ret
	  
;STR_OUT   ENDP
   ;---------------------------------------------
   ;register out
   ;---------------------------------------------
   reg_out:
           nop
		   mov di,reg_str
		   call STR_OUT
		   ;---------------------------------------------------
		   ;mov ax,5678h
		   mov [x100],ax
		   call data_out
		   mov al,[temp4]
		   mov [ax_str+3],al
		   mov al,[temp3]
		   mov [ax_str+4],al
		   mov al,[temp2]
		   mov [ax_str+5],al
		   mov al,[temp1]
		   mov [ax_str+6],al 
		   mov di,ax_str
		   call STR_OUT
		   ;-----------------------------------------------------
		   mov [x100],bx
		   call data_out
		   mov al,[temp4]
		   mov [bx_str+3],al
		   mov al,[temp3]
		   mov [bx_str+4],al
		   mov al,[temp2]
		   mov [bx_str+5],al
		   mov al,[temp1]
		   mov [bx_str+6],al 
		   mov di,bx_str
		   call STR_OUT
		  ;------------------------------------------------------- 
		   mov [x100],cx
		   call data_out
		   mov al,[temp4]
		   mov [cx_str+3],al
		   mov al,[temp3]
		   mov [cx_str+4],al
		   mov al,[temp2]
		   mov [cx_str+5],al
		   mov al,[temp1]
		   mov [cx_str+6],al 
		   mov di,cx_str
		   call STR_OUT
		  ;------------------------------------------------------- 
		   mov [x100],dx
		   call data_out
		   mov al,[temp4]
		   mov [dx_str+3],al
		   mov al,[temp3]
		   mov [dx_str+4],al
		   mov al,[temp2]
		   mov [dx_str+5],al
		   mov al,[temp1]
		   mov [dx_str+6],al 
		   mov di,dx_str
		   call STR_OUT
		  ;-------------------------------------------------------- 
		   mov ax,cs
		   mov [x100],ax
		   call data_out
		   mov al,[temp4]
		   mov [cs_str+3],al
		   mov al,[temp3]
		   mov [cs_str+4],al
		   mov al,[temp2]
		   mov [cs_str+5],al
		   mov al,[temp1]
		   mov [cs_str+6],al 
		   mov di,cs_str
		   call STR_OUT
		   ;-------------------------------------------------------
		   mov ax,ds
		   mov [x100],ax
		   call data_out
		   mov al,[temp4]
		   mov [ds_str+3],al
		   mov al,[temp3]
		   mov [ds_str+4],al
		   mov al,[temp2]
		   mov [ds_str+5],al
		   mov al,[temp1]
		   mov [ds_str+6],al 
		   mov di,ds_str
		   call STR_OUT
		   ;-------------------------------------------------------
		   mov ax,ss
		   mov [x100],ax
		   call data_out
		   mov al,[temp4]
		   mov [ss_str+3],al
		   mov al,[temp3]
		   mov [ss_str+4],al
		   mov al,[temp2]
		   mov [ss_str+5],al
		   mov al,[temp1]
		   mov [ss_str+6],al 
		   mov di,ss_str
		   call STR_OUT
		   	   
		  ;-------------------------------------------------------- 
		   mov ax,es
		   mov [x100],ax
		   call data_out
		   mov al,[temp4]
		   mov [es_str+3],al
		   mov al,[temp3]
		   mov [es_str+4],al
		   mov al,[temp2]
		   mov [es_str+5],al
		   mov al,[temp1]
		   mov [es_str+6],al 
		   mov di,es_str
		   call STR_OUT
		   ;-----------------------------------------------------------
		   mov ax,sp
		   mov [x100],ax
		   call data_out
		   mov al,[temp4]
		   mov [sp_str+3],al
		   mov al,[temp3]
		   mov [sp_str+4],al
		   mov al,[temp2]
		   mov [sp_str+5],al
		   mov al,[temp1]
		   mov [sp_str+6],al 
		   mov di,sp_str
		   call STR_OUT
		   ;-----------------------------------------------------------
		   mov ax,start
		   mov [x100],ax
		   call data_out
		   mov al,[temp4]
		   mov [ip_str+3],al
		   mov al,[temp3]
		   mov [ip_str+4],al
		   mov al,[temp2]
		   mov [ip_str+5],al
		   mov al,[temp1]
		   mov [ip_str+6],al 
		   mov di,ip_str
		   call STR_OUT
		   ;-----------------------------------------------------------
		   ;inc [cnt_55]
		   mov ax,[cnt_55]
		   inc ax
		   mov [cnt_55],ax
		   mov [x100],ax
		   call data_out
		   mov al,[temp4]
		   mov [cnt_55_str+3],al
		   mov al,[temp3]
		   mov [cnt_55_str+4],al
		   mov al,[temp2]
		   mov [cnt_55_str+5],al
		   mov al,[temp1]
		   mov [cnt_55_str+6],al 
		   mov di,cnt_55_str
		   call STR_OUT
		   
		   ;-----------------------------------------------------------
		   mov di,reg_str
		   call STR_OUT
           ret
   ;----------------------------------------------
    STR1  DB 'i8088-HELLO boy or girl!' ,13,10,'$'
    STR2  DB  0AH,0DH,'  ',0dh,0ah,'$'   	
	STR3  db 'ex005---8255 key demo',13,10,'$'
	STR4  db  'key0 event happen!',13,10,'$'
	STR5  db  'nmi happen!',13,10,'$'
	
	LED_CODE  db 0C0h,0F9h,0A4H,0B0H,99H,92H,82H,0F8H,80H,90H
	
	temp  db 'temp=1234h',13,10,'$'
	temp1 db 'a'
    temp2 db  'b'
    temp3 db   'c'
    temp4 db  'd'	
    x100  dw   0ABCDh 
	
	reg_str  db  '----------8088 CPU Register Out-------------',13,10,'$' 
	ax_str  db  'AX=1234h',13,10,'$' 
	bx_str  db  'BX=5678h',13,10,'$' 
	cx_str  db  'CX=ABCDh',13,10,'$' 
	dx_str  db  'DX=EF00h',13,10,'$' 
	cs_str  db  'CS=1234h',13,10,'$' 
	ds_str  db  'DS=5678h',13,10,'$' 
	ss_str  db  'SS=ABCDh',13,10,'$' 
	es_str  db  'ES=EF00h',13,10,'$' 
	sp_str  db  'SP=EF00h',13,10,'$' 
	ip_str  db  'IP=EF00h',13,10,'$' 
	
	
	cnt_55_str    db  'x==0000h',13,10,'$'
	
	
	dat_595   db  00h
	cnt_55    dw  0000h
	
	
   
   db 55h,55h,55h,55h,55h,55h  ;程序结束标志，监控bios程序，收到后自动跳转到内存0000:2000处执行
;----------------------------------------------------------------------------------------------


