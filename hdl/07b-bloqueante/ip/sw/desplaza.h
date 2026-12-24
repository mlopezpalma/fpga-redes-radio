/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 07b-bloqueante: Retardo de tres ciclos. Igual en cualquier procesador: solo cambia la base. */
#ifndef DESPLAZA_H
#define DESPLAZA_H
#include <stdint.h>

#define DESPLAZA_TAMANO 0x10u
#define DESPLAZA_ID 0x07B00100u

/* ID: Identificador: 07B, versión 1.0 */
#define DESPLAZA_ID_OFS 0x00u
#define DESPLAZA_ID_RESET 0x07B00100u

/* CTRL: Control */
#define DESPLAZA_CTRL_OFS 0x04u
#define DESPLAZA_CTRL_EN_POS 0u
#define DESPLAZA_CTRL_EN_MSK 0x00000001u

/* X: Entrada x del registro de desplazamiento */
#define DESPLAZA_X_OFS 0x08u
#define DESPLAZA_X_VALOR_POS 0u
#define DESPLAZA_X_VALOR_MSK 0x000000FFu

/* Y: Salida y = x de tres ciclos antes */
#define DESPLAZA_Y_OFS 0x0Cu
#define DESPLAZA_Y_VALOR_POS 0u
#define DESPLAZA_Y_VALOR_MSK 0x000000FFu

/* acceso: base es la dirección del periférico para el procesador */
#define DESPLAZA_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define DESPLAZA_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define DESPLAZA_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un desplaza de esta versión; -1 si no */
int desplaza_comprueba(uintptr_t base);
uint32_t desplaza_ctrl_en(uintptr_t base);
void desplaza_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t desplaza_x_valor(uintptr_t base);
void desplaza_pon_x_valor(uintptr_t base, uint32_t v);
uint32_t desplaza_y_valor(uintptr_t base);

#endif
