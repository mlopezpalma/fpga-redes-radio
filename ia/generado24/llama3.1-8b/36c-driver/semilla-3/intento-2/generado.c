#ifndef PRBS_H
#define PRBS_H
#include <stdint.h>

#define PRBS_TAMANO 0x10u
#define PRBS_ID 0x36C00100u

/* ID: Identificador: 36C, versión 1.0 */
#define PRBS_ID_OFS 0x00u
#define PRBS_ID_RESET 0x36C00100u

/* CTRL: Control */
#define PRBS_CTRL_OFS 0x04u
#define PRBS_CTRL_EN_POS 0u
#define PRBS_CTRL_EN_MSK 0x00000001u
#define PRBS_CTRL_INYECTA_POS 1u
#define PRBS_CTRL_INYECTA_MSK 0x00000002u

/* ERRORES: Bits erróneos contados por el comprobador */
#define PRBS_ERRORES_OFS 0x08u

/* acceso: base es la dirección del periférico para el procesador */
#define PRBS_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define PRBS_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define PRBS_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un prbs de esta versión; -1 si no */
int prbs_comprueba(uintptr_t base);
uint32_t prbs_ctrl_en(uintptr_t base);
void prbs_pon_ctrl_en(uintptr_t base, uint32_t v);
void prbs_dispara_ctrl_inyecta(uintptr_t base);
uint32_t prbs_errores_valor(uintptr_t base);

/* Funciones adicionales */
void prbs_pon_ctrl_inyecta(uintptr_t base, uint32_t v) {
    PRBS_REG(base, PRBS_CTRL_OFS) = (PRBS_PON(PRBS_CTRL_INYECTA_POS, v) | PRBS_REG(base, PRBS_CTRL_OFS));
}

void prbs_dispara_ctrl_inyecta(uintptr_t base) {
    prbs_pon_ctrl_inyecta(base, 1);
}

int usleep(unsigned usec);

#endif
