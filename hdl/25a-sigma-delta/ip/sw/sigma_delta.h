/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 25a-sigma-delta: DAC sigma-delta de 1 bit. Igual en cualquier procesador: solo cambia la base. */
#ifndef SIGMA_DELTA_H
#define SIGMA_DELTA_H
#include <stdint.h>

#define SIGMA_DELTA_TAMANO 0x10u
#define SIGMA_DELTA_ID 0x25A00100u

/* ID: Identificador: 25A, versión 1.0 */
#define SIGMA_DELTA_ID_OFS 0x00u
#define SIGMA_DELTA_ID_RESET 0x25A00100u

/* CTRL: Control */
#define SIGMA_DELTA_CTRL_OFS 0x04u
#define SIGMA_DELTA_CTRL_EN_POS 0u
#define SIGMA_DELTA_CTRL_EN_MSK 0x00000001u

/* MUESTRA: Muestra con signo que se convierte (complemento a 2) */
#define SIGMA_DELTA_MUESTRA_OFS 0x08u
#define SIGMA_DELTA_MUESTRA_VALOR_POS 0u
#define SIGMA_DELTA_MUESTRA_VALOR_MSK 0x0000FFFFu

/* ORDEN: Orden del modulador */
#define SIGMA_DELTA_ORDEN_OFS 0x0Cu
#define SIGMA_DELTA_ORDEN_RESET 0x00000002u
#define SIGMA_DELTA_ORDEN_VALOR_POS 0u
#define SIGMA_DELTA_ORDEN_VALOR_MSK 0x00000003u

/* acceso: base es la dirección del periférico para el procesador */
#define SIGMA_DELTA_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define SIGMA_DELTA_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define SIGMA_DELTA_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un sigma_delta de esta versión; -1 si no */
int sigma_delta_comprueba(uintptr_t base);
uint32_t sigma_delta_ctrl_en(uintptr_t base);
void sigma_delta_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t sigma_delta_muestra_valor(uintptr_t base);
void sigma_delta_pon_muestra_valor(uintptr_t base, uint32_t v);
uint32_t sigma_delta_orden_valor(uintptr_t base);

#endif
