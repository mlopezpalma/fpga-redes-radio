/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 37a-hamming: Codificador y decodificador SECDED (72,64). Igual en cualquier procesador: solo cambia la base. */
#ifndef SECDED_H
#define SECDED_H
#include <stdint.h>

#define SECDED_TAMANO 0x10u
#define SECDED_ID 0x37A00100u

/* ID: Identificador: 37A, versión 1.0 */
#define SECDED_ID_OFS 0x00u
#define SECDED_ID_RESET 0x37A00100u

/* CTRL: Control */
#define SECDED_CTRL_OFS 0x04u
#define SECDED_CTRL_IRQ_EN_POS 0u
#define SECDED_CTRL_IRQ_EN_MSK 0x00000001u

/* ESTADO: Avisos del decodificador; escribir 1 borra */
#define SECDED_ESTADO_OFS 0x08u
#define SECDED_ESTADO_SIMPLE_POS 0u
#define SECDED_ESTADO_SIMPLE_MSK 0x00000001u
#define SECDED_ESTADO_DOBLE_POS 1u
#define SECDED_ESTADO_DOBLE_MSK 0x00000002u
#define SECDED_ESTADO_DESB_PAL_POS 2u
#define SECDED_ESTADO_DESB_PAL_MSK 0x00000004u
#define SECDED_ESTADO_DESB_DEC_POS 3u
#define SECDED_ESTADO_DESB_DEC_MSK 0x00000008u

/* SINDROME: Síndrome de la última palabra decodificada */
#define SECDED_SINDROME_OFS 0x0Cu
#define SECDED_SINDROME_VALOR_POS 0u
#define SECDED_SINDROME_VALOR_MSK 0x0000007Fu

/* acceso: base es la dirección del periférico para el procesador */
#define SECDED_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define SECDED_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define SECDED_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un secded de esta versión; -1 si no */
int secded_comprueba(uintptr_t base);
uint32_t secded_ctrl_irq_en(uintptr_t base);
void secded_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t secded_estado_simple(uintptr_t base);
void secded_borra_estado_simple(uintptr_t base);
uint32_t secded_estado_doble(uintptr_t base);
void secded_borra_estado_doble(uintptr_t base);
uint32_t secded_estado_desb_pal(uintptr_t base);
void secded_borra_estado_desb_pal(uintptr_t base);
uint32_t secded_estado_desb_dec(uintptr_t base);
void secded_borra_estado_desb_dec(uintptr_t base);
uint32_t secded_sindrome_valor(uintptr_t base);

#endif
