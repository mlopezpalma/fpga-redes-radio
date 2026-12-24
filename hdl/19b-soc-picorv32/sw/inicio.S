# Arranque mínimo: pila al final de la RAM de 4 KiB, salta a main y se para.
    .section .text.inicio
    .global _start
_start:
    li   sp, 0x1000
    call main
1:  j    1b
