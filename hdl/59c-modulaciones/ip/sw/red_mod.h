/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 59c-modulaciones: Red de modulaciones 28-32-16-7. Igual en cualquier procesador: solo cambia la base. */
#ifndef RED_MOD_H
#define RED_MOD_H
#include <stdint.h>

#define RED_MOD_TAMANO 0x10u
#define RED_MOD_ID 0x59C00100u

/* ID: Identificador: 59C, versión 1.0 */
#define RED_MOD_ID_OFS 0x00u
#define RED_MOD_ID_RESET 0x59C00100u

/* CTRL: Control */
#define RED_MOD_CTRL_OFS 0x04u
#define RED_MOD_CTRL_IRQ_EN_POS 0u
#define RED_MOD_CTRL_IRQ_EN_MSK 0x00000001u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define RED_MOD_ESTADO_OFS 0x08u
#define RED_MOD_ESTADO_RES_POS 0u
#define RED_MOD_ESTADO_RES_MSK 0x00000001u
#define RED_MOD_ESTADO_DESB_POS 1u
#define RED_MOD_ESTADO_DESB_MSK 0x00000002u
#define RED_MOD_ESTADO_LISTO_POS 2u
#define RED_MOD_ESTADO_LISTO_MSK 0x00000004u

/* OCUPACION: Resultados en el FIFO de salida */
#define RED_MOD_OCUPACION_OFS 0x0Cu
#define RED_MOD_OCUPACION_VALOR_POS 0u
#define RED_MOD_OCUPACION_VALOR_MSK 0x00000007u

/* acceso: base es la dirección del periférico para el procesador */
#define RED_MOD_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define RED_MOD_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define RED_MOD_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un red_mod de esta versión; -1 si no */
int red_mod_comprueba(uintptr_t base);
uint32_t red_mod_ctrl_irq_en(uintptr_t base);
void red_mod_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t red_mod_estado_res(uintptr_t base);
void red_mod_borra_estado_res(uintptr_t base);
uint32_t red_mod_estado_desb(uintptr_t base);
void red_mod_borra_estado_desb(uintptr_t base);
uint32_t red_mod_estado_listo(uintptr_t base);
uint32_t red_mod_ocupacion_valor(uintptr_t base);

#endif
