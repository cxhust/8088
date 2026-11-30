/* tiny_stdarg.h */
#ifndef TINY_STDARG_H
#define TINY_STDARG_H

typedef char * va_list;

#define va_start(ap, parmN) (ap = (va_list)(&parmN + 1))
#define va_arg(ap, type) (*(type *)((ap += sizeof(type)), (ap - sizeof(type))))
#define va_end(ap)

#endif