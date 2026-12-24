/* RAM de 4 KiB en 0x0: código y constantes abajo; 0x800–0xCFF, datos del banco */
MEMORY { RAM (rwx) : ORIGIN = 0x00000000, LENGTH = 0x800 }
SECTIONS {
    .text : { *(.text.inicio) *(.text*) *(.rodata*) *(.srodata*) } > RAM
    .data : { *(.data*) *(.sdata*) *(.bss*) *(.sbss*) } > RAM
}
