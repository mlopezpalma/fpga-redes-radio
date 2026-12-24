/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 40b-kalman: Filtro de Kalman de inclinación con sesgo. Igual en cualquier procesador: solo cambia la base. */
#ifndef KALMAN_H
#define KALMAN_H
#include <stdint.h>

#define KALMAN_TAMANO 0x10u
#define KALMAN_ID 0x40B00100u

/* ID: Identificador: 40B, versión 1.0 */
#define KALMAN_ID_OFS 0x00u
#define KALMAN_ID_RESET 0x40B00100u

/* K0: Ganancia del ángulo de la última muestra aceptada, Q0.24 */
#define KALMAN_K0_OFS 0x04u
#define KALMAN_K0_VALOR_POS 0u
#define KALMAN_K0_VALOR_MSK 0x00FFFFFFu

/* ESTADO: Estado del flujo de salida */
#define KALMAN_ESTADO_OFS 0x08u
#define KALMAN_ESTADO_OCUPACION_POS 0u
#define KALMAN_ESTADO_OCUPACION_MSK 0x0000001Fu
#define KALMAN_ESTADO_DESB_POS 8u
#define KALMAN_ESTADO_DESB_MSK 0x00000100u
#define KALMAN_ESTADO_ANOM_POS 9u
#define KALMAN_ESTADO_ANOM_MSK 0x00000200u

/* acceso: base es la dirección del periférico para el procesador */
#define KALMAN_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define KALMAN_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define KALMAN_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un kalman de esta versión; -1 si no */
int kalman_comprueba(uintptr_t base);
uint32_t kalman_k0_valor(uintptr_t base);
uint32_t kalman_estado_ocupacion(uintptr_t base);
uint32_t kalman_estado_desb(uintptr_t base);
void kalman_borra_estado_desb(uintptr_t base);
uint32_t kalman_estado_anom(uintptr_t base);
void kalman_borra_estado_anom(uintptr_t base);

#endif
