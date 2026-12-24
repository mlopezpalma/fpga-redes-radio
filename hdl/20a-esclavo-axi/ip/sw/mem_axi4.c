/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "mem_axi4.h"

int mem_axi4_comprueba(uintptr_t base)
{
    (void)base;
    return 0;   /* el núcleo no tiene registro de identificación */
}

uint32_t mem_axi4_m0_valor(uintptr_t base)
{
    return MEM_AXI4_REG(base, MEM_AXI4_M0_OFS);
}

void mem_axi4_pon_m0_valor(uintptr_t base, uint32_t v)
{
    MEM_AXI4_REG(base, MEM_AXI4_M0_OFS) = v;
}

uint32_t mem_axi4_m1_valor(uintptr_t base)
{
    return MEM_AXI4_REG(base, MEM_AXI4_M1_OFS);
}

void mem_axi4_pon_m1_valor(uintptr_t base, uint32_t v)
{
    MEM_AXI4_REG(base, MEM_AXI4_M1_OFS) = v;
}

uint32_t mem_axi4_m255_valor(uintptr_t base)
{
    return MEM_AXI4_REG(base, MEM_AXI4_M255_OFS);
}

void mem_axi4_pon_m255_valor(uintptr_t base, uint32_t v)
{
    MEM_AXI4_REG(base, MEM_AXI4_M255_OFS) = v;
}
