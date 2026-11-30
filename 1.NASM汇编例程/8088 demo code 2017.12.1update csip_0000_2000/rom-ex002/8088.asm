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
   org  0efffh
start:
      nop
	  ;MOV DX,800H   ;800H是板子上8个LED的端口地址号
	  mov dx,led_port
      MOV AL,0aaH   ;一亮一灭间隔点亮
      OUT DX,AL
	  
	  mov cx,0
	  loop $
	  
	  mov dx,led_port
      MOV AL,00H   ;一亮一灭间隔点亮
      OUT DX,AL
	  
	  mov cx,0
	  loop $
	  
	  jmp start
   nop
   nop
   nop
   nop

   TIMES 0FFF0H-($-$$) DB 0
   ;JMP  word 0F000H:label ;Not clear why but need long jump for board hardware
   jmp word 0f000h:0000h
   
   ;db 55h,55h,55h,55h,55h,55h  ;程序结束标志，监控bios程序，收到后自动跳转到内存0000:2000处执行
;----------------------------------------------------------------------------------------------


