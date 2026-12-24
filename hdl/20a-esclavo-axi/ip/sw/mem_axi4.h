/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 20a-esclavo-axi: Memoria AXI4 de 256 palabras. Igual en cualquier procesador: solo cambia la base. */
#ifndef MEM_AXI4_H
#define MEM_AXI4_H
#include <stdint.h>

#define MEM_AXI4_TAMANO 0x400u

/* M0: Palabra 0 de la memoria */
#define MEM_AXI4_M0_OFS 0x00u

/* M1: Palabra 1 */
#define MEM_AXI4_M1_OFS 0x04u

/* M255: Palabra 255, la última */
#define MEM_AXI4_M255_OFS 0x3FCu

/* acceso: base es la dirección del periférico para el procesador */
#define MEM_AXI4_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define MEM_AXI4_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define MEM_AXI4_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un mem_axi4 de esta versión; -1 si no */
int mem_axi4_comprueba(uintptr_t base);
uint32_t mem_axi4_m0_valor(uintptr_t base);
void mem_axi4_pon_m0_valor(uintptr_t base, uint32_t v);
uint32_t mem_axi4_m1_valor(uintptr_t base);
void mem_axi4_pon_m1_valor(uintptr_t base, uint32_t v);
uint32_t mem_axi4_m255_valor(uintptr_t base);
void mem_axi4_pon_m255_valor(uintptr_t base, uint32_t v);

#endif
