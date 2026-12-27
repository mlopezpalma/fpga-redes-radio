/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 33f-morfologia: Umbral y morfología 3 × 3. Igual en cualquier procesador: solo cambia la base. */
#ifndef MORFOLOGIA_H
#define MORFOLOGIA_H
#include <stdint.h>

#define MORFOLOGIA_TAMANO 0x20u
#define MORFOLOGIA_ID 0x33F00100u

/* ID: Identificador: 33F, versión 1.0 */
#define MORFOLOGIA_ID_OFS 0x00u
#define MORFOLOGIA_ID_RESET 0x33F00100u

/* ANCHO: Píxeles por línea (ANCHO) */
#define MORFOLOGIA_ANCHO_OFS 0x04u
#define MORFOLOGIA_ANCHO_RESET 0x00000280u
#define MORFOLOGIA_ANCHO_VALOR_POS 0u
#define MORFOLOGIA_ANCHO_VALOR_MSK 0x00000FFFu

/* CTRL: Control */
#define MORFOLOGIA_CTRL_OFS 0x08u
#define MORFOLOGIA_CTRL_MODO_POS 0u
#define MORFOLOGIA_CTRL_MODO_MSK 0x00000003u

/* UMBRAL: Un píxel es 1 si es mayor que UMBRAL */
#define MORFOLOGIA_UMBRAL_OFS 0x0Cu
#define MORFOLOGIA_UMBRAL_RESET 0x00000080u
#define MORFOLOGIA_UMBRAL_VALOR_POS 0u
#define MORFOLOGIA_UMBRAL_VALOR_MSK 0x000000FFu

/* ESTADO: Estado del flujo de salida */
#define MORFOLOGIA_ESTADO_OFS 0x10u
#define MORFOLOGIA_ESTADO_OCUPACION_POS 0u
#define MORFOLOGIA_ESTADO_OCUPACION_MSK 0x0000001Fu

/* acceso: base es la dirección del periférico para el procesador */
#define MORFOLOGIA_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define MORFOLOGIA_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define MORFOLOGIA_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un morfologia de esta versión; -1 si no */
int morfologia_comprueba(uintptr_t base);
uint32_t morfologia_ancho_valor(uintptr_t base);
uint32_t morfologia_ctrl_modo(uintptr_t base);
void morfologia_pon_ctrl_modo(uintptr_t base, uint32_t v);
uint32_t morfologia_umbral_valor(uintptr_t base);
void morfologia_pon_umbral_valor(uintptr_t base, uint32_t v);
uint32_t morfologia_estado_ocupacion(uintptr_t base);

#endif
