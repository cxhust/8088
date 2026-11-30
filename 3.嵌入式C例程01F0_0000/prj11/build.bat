..\tools\ml.exe /c /AT /Zm /Zi rtl.asm    
..\tools\dmc.exe -mt -0 -c -g  -ND  main.c      
..\tools\optlink.exe /TINY   /NODEF:SDS rtl.obj main.obj, debug.com  /MAP  /Fm  debug.map