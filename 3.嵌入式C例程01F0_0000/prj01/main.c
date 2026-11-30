extern void write_port(int addr,int dat);
extern int read_port(int addr);
extern int add(int x,int y);
void  uart_send(char x)
{
 int temp;
  while(1)
  {
   temp=read_port(0x1f5);
   if((temp&0x20)==0x20)
   {
    break;
    }
   }
  write_port(0x1f0,x);
 }

void uart_str_send(void)
{
 int i=0;
 char str[]="Hello World!\r\n";
 char *p;
 p=str;
 while(*p!='\0')
  {
    uart_send(*p);
    p++;
   }
/*
 for(i=0;i<14;i++)
   {
     uart_send(str[i]);
    }
*/
 }

char  str1[]={0x55,0x55,0x55,0x55,0x55,0x55};
void  main()
{
  int i=0;
  int zz=0;
  zz=add(4,6);
   while(1)
   {
/*
    asm{
        MOV DX,0800H  
        MOV AL,0aaH  
        OUT DX,AL
            }
*/
   zz=read_port(0x202)&0x0f;
   if(zz==0x0f)
    {
     write_port(0x800,0xf0);
      }
    else
     {
       write_port(0x800,0x55);
      }
    uart_send('A');
    uart_str_send();
    for(i=0;i<5000;i++);
    for(i=0;i<5000;i++);
    for(i=0;i<5000;i++);
    for(i=0;i<5000;i++);
    write_port(0x800,0x00);
    for(i=0;i<5000;i++);
    for(i=0;i<5000;i++);
    for(i=0;i<5000;i++);
    for(i=0;i<5000;i++);
    i+=5;
    }
 }
