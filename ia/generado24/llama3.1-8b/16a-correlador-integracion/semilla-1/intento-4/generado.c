#include <stdint.h>

#define CORRELADOR_TAMANO 0x10u
#define CORRELADOR_ID 0x16A00100u
/* ID: Identificador: 16A, versión 1.0 */
#define CORRELADOR_ID_OFS 0x00u
#define CORRELADOR_ID_RESET 0x16A00100u

/* CTRL: Control */
#define CORRELADOR_CTRL_OFS 0x04u
#define CORRELADOR_CTRL_RESET 0x00000001u
#define CORRELADOR_CTRL_EN_POS 0u
#define CORRELADOR_CTRL_EN_MSK 0x00000001u
#define CORRELADOR_CTRL_IRQ_EN_POS 1u
#define CORRELADOR_CTRL_IRQ_EN_MSK 0x00000002u

/* MUESTRAS: Muestras por bloque (2^LN) */
#define CORRELADOR_MUESTRAS_OFS 0x08u
#define CORRELADOR_MUESTRAS_RESET 0x00000040u
#define CORRELADOR_MUESTRAS_VALOR_POS 0u
#define CORRELADOR_MUESTRAS_VALOR_MSK 0x0000FFFFu

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define CORRELADOR_ESTADO_OFS 0x0Cu
#define CORRELADOR_ESTADO_BLOQUE_POS 0u
#define CORRELADOR_ESTADO_BLOQUE_MSK 0x00000001u
#define CORRELADOR_ESTADO_DESB_POS 1u
#define CORRELADOR_ESTADO_DESB_MSK 0x00000002u
#define CORRELADOR_ESTADO_OCUPACION_POS 8u
#define CORRELADOR_ESTADO_OCUPACION_MSK 0x00001F00u

/* acceso: base es la dirección del periférico para el procesador */
#define CORRELADOR_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define CORRELADOR_CAMPO(v, c, msk, pos) (((v) & (msk)) >> (pos))
#define CORRELADOR_PON(c, x, msk, pos) (((uint32_t)(x) << (pos)) & (msk))

/* 0 si en base hay un correlador de esta versión; -1 si no */
int correlador_comprueba(uintptr_t base);
uint32_t correlador_ctrl_en(uintptr_t base);
void correlador_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t correlador_ctrl_irq_en(uintptr_t base);
void correlador_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t correlador_muestras_valor(uintptr_t base);
uint32_t correlador_estado_bloque(uintptr_t base);
void correlador_borra_estado_bloque(uintptr_t base);
uint32_t correlador_estado_desb(uintptr_t base);
void correlador_borra_estado_desb(uintptr_t base);
uint32_t correlador_estado_ocupacion(uintptr_t base);

/* Driver bare-metal para la IP correlador_axi */

int corr_inicia(uintptr_t base) {
    uint32_t id = CORRELADOR_REG(base, CORRELADOR_ID_OFS);
    if (id != CORRELADOR_ID_RESET) return -1; /* No es un correlador de esta versión */
    
    uint32_t ctrl = CORRELADOR_REG(base, CORRELADOR_CTRL_OFS);
    correlador_pon_ctrl_en(base, 0); /* Desactiva EN */

    correlador_borra_estado_desb(base); /* Borra DESB */

    return 1; /* Comienza un bloque de cero */
}

int corr_atiende(uintptr_t base) {
    uint32_t ctrl = CORRELADOR_REG(base, CORRELADOR_CTRL_OFS);
    if (CORRELADOR_CAMPO(ctrl, CORRELADOR_CTRL_EN_MSK, CORRELADOR_CTRL_EN_MSK, CORRELADOR_CTRL_EN_POS)) { 
        /* Si EN está activo */
        return 1; /* Ha terminado un bloque */
    } else {
        return 0; /* No era suyo */
    }
}

void corr_borra_estado_desb(uintptr_t base) {
    uint32_t estado = CORRELADOR_REG(base, CORRELADOR_ESTADO_OFS);
    CORRELADOR_REG(base, CORRELADOR_ESTADO_OFS) = 
        (estado & ~CORRELADOR_PON(CORRELADOR_ESTADO_DESB_MSK, 1, CORRELADOR_ESTADO_DESB_MSK, CORRELADOR_ESTADO_DESB_POS));
}
