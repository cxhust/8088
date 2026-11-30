###############################################################################
# Makefile for project 
###############################################################################

## General options
PROJECT = 
MCU = 8086
COMPILER = "Digital Mars C"
TARGET = Debug
SHELL = C:\WINDOWS\system32\cmd.exe

## Tools general options
ASMFLAGS=/c /Zm /Zi /Zd /Zf
CCFLAGS=-g -mt -0 -c
#CCFLAGS= -mt 
#LDFLAGS=/CO /NODEF:SDS /NOD /DEB /DEBUGB /STACK:1024
LDFLAGS=/TINY

## Processing Tools
CC=dmc.exe
ASM=ml.exe
LD=optlink.exe
#  C:/Users/cxhus/AppData/Local/Temp/b85b4c07cf464bdb9f9c18cabb40784e/8086/Debug/Debug.exe: TOOL=LD
#     C:/Users/cxhus/AppData/Local/Temp/b85b4c07cf464bdb9f9c18cabb40784e/8086/Debug/main.obj: TOOL=CC
#        C:/Users/cxhus/AppData/Local/Temp/b85b4c07cf464bdb9f9c18cabb40784e/8086/main.c
#     C:/Users/cxhus/AppData/Local/Temp/b85b4c07cf464bdb9f9c18cabb40784e/8086/Debug/rtl.obj: TOOL=ASM
#        C:/Users/cxhus/AppData/Local/Temp/b85b4c07cf464bdb9f9c18cabb40784e/8086/rtl.asm
#     C:/Users/cxhus/AppData/Local/Temp/b85b4c07cf464bdb9f9c18cabb40784e/8086/Debug/board.obj: TOOL=CC
#        C:/Users/cxhus/AppData/Local/Temp/b85b4c07cf464bdb9f9c18cabb40784e/8086/board.c
#     C:/Users/cxhus/AppData/Local/Temp/b85b4c07cf464bdb9f9c18cabb40784e/8086/Debug/calc.obj: TOOL=CC
#        C:/Users/cxhus/AppData/Local/Temp/b85b4c07cf464bdb9f9c18cabb40784e/8086/calc.c
#     C:/Users/cxhus/AppData/Local/Temp/b85b4c07cf464bdb9f9c18cabb40784e/8086/math.lib

# Build tree:
all:	Debug

Debug:	Debug.COM

Debug.COM:	main.obj rtl.obj  ../math.lib 
	$(LD) $(LDFLAGS) rtl.obj+main.obj,Debug.COM

main.obj:	../main.c 
	$(CC) $(CCFLAGS) -omain.obj ../main.c

rtl.obj:	../rtl.asm 
	$(ASM) $(ASMFLAGS) ../rtl.asm


# tidy - delete all temporary files which are not involved in the target generation
tidy:

# cleanup - delete all generated files
clean:	tidy
	rm -rf Debug.COM
	rm -rf main.obj
	rm -rf rtl.obj
	rm -rf board.obj
	rm -rf calc.obj
