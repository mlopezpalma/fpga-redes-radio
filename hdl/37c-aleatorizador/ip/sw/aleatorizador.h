/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 37c-aleatorizador: Aleatorizador x^7 + x^4 + 1. Igual en cualquier procesador: solo cambia la base. */
#ifndef ALEATORIZADOR_H
#define ALEATORIZADOR_H
#include <stdint.h>

#define ALEATORIZADOR_TAMANO 0x10u
#define ALEATORIZADOR_ID 0x37C00100u

/* ID: Identificador: 37C, versión 1.0 */
#define ALEATORIZADOR_ID_OFS 0x00u
#define ALEATORIZADOR_ID_RESET 0x37C00100u

/* CTRL: Modo y carga de la semilla */
#define ALEATORIZADOR_CTRL_OFS 0x04u
#define ALEATORIZADOR_CTRL_AUTOSINC_POS 0u
#define ALEATORIZADOR_CTRL_AUTOSINC_MSK 0x00000001u
#define ALEATORIZADOR_CTRL_DESHACER_POS 1u
#define ALEATORIZADOR_CTRL_DESHACER_MSK 0x00000002u
#define ALEATORIZADOR_CTRL_CARGA_POS 2u
#define ALEATORIZADOR_CTRL_CARGA_MSK 0x00000004u

/* SEMILLA: Estado inicial del modo aditivo */
#define ALEATORIZADOR_SEMILLA_OFS 0x08u
#define ALEATORIZADOR_SEMILLA_RESET 0x0000007Fu
#define ALEATORIZADOR_SEMILLA_VALOR_POS 0u
#define ALEATORIZADOR_SEMILLA_VALOR_MSK 0x0000007Fu

/* ESTADO: Estado del flujo de salida */
#define ALEATORIZADOR_ESTADO_OFS 0x0Cu
#define ALEATORIZADOR_ESTADO_OCUPACION_POS 0u
#define ALEATORIZADOR_ESTADO_OCUPACION_MSK 0x0000001Fu
#define ALEATORIZADOR_ESTADO_DESB_POS 8u
#define ALEATORIZADOR_ESTADO_DESB_MSK 0x00000100u

/* acceso: base es la dirección del periférico para el procesador */
#define ALEATORIZADOR_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define ALEATORIZADOR_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define ALEATORIZADOR_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un aleatorizador de esta versión; -1 si no */
int aleatorizador_comprueba(uintptr_t base);
uint32_t aleatorizador_ctrl_autosinc(uintptr_t base);
void aleatorizador_pon_ctrl_autosinc(uintptr_t base, uint32_t v);
uint32_t aleatorizador_ctrl_deshacer(uintptr_t base);
void aleatorizador_pon_ctrl_deshacer(uintptr_t base, uint32_t v);
void aleatorizador_dispara_ctrl_carga(uintptr_t base);
uint32_t aleatorizador_semilla_valor(uintptr_t base);
void aleatorizador_pon_semilla_valor(uintptr_t base, uint32_t v);
uint32_t aleatorizador_estado_ocupacion(uintptr_t base);
uint32_t aleatorizador_estado_desb(uintptr_t base);
void aleatorizador_borra_estado_desb(uintptr_t base);

#endif
