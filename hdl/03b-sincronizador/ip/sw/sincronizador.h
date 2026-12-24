/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 03b-sincronizador: Puente de sincronización entre dos relojes. Igual en cualquier procesador: solo cambia la base. */
#ifndef SINCRONIZADOR_H
#define SINCRONIZADOR_H
#include <stdint.h>

#define SINCRONIZADOR_TAMANO 0x10u
#define SINCRONIZADOR_ID 0x03B00100u

/* ID: Identificador: 03B, versión 1.0 */
#define SINCRONIZADOR_ID_OFS 0x00u
#define SINCRONIZADOR_ID_RESET 0x03B00100u

/* CTRL: Control (dominio A, el del bus) */
#define SINCRONIZADOR_CTRL_OFS 0x04u
#define SINCRONIZADOR_CTRL_NIVEL_POS 0u
#define SINCRONIZADOR_CTRL_NIVEL_MSK 0x00000001u
#define SINCRONIZADOR_CTRL_PULSO_POS 1u
#define SINCRONIZADOR_CTRL_PULSO_MSK 0x00000002u

/* ESTADO: Estado */
#define SINCRONIZADOR_ESTADO_OFS 0x08u
#define SINCRONIZADOR_ESTADO_OCUPADO_POS 0u
#define SINCRONIZADOR_ESTADO_OCUPADO_MSK 0x00000001u
#define SINCRONIZADOR_ESTADO_NIVEL_B_POS 1u
#define SINCRONIZADOR_ESTADO_NIVEL_B_MSK 0x00000002u

/* FORMA: Forma del núcleo */
#define SINCRONIZADOR_FORMA_OFS 0x0Cu
#define SINCRONIZADOR_FORMA_RESET 0x00000002u
#define SINCRONIZADOR_FORMA_N_POS 0u
#define SINCRONIZADOR_FORMA_N_MSK 0x0000000Fu

/* acceso: base es la dirección del periférico para el procesador */
#define SINCRONIZADOR_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define SINCRONIZADOR_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define SINCRONIZADOR_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un sincronizador de esta versión; -1 si no */
int sincronizador_comprueba(uintptr_t base);
uint32_t sincronizador_ctrl_nivel(uintptr_t base);
void sincronizador_pon_ctrl_nivel(uintptr_t base, uint32_t v);
void sincronizador_dispara_ctrl_pulso(uintptr_t base);
uint32_t sincronizador_estado_ocupado(uintptr_t base);
uint32_t sincronizador_estado_nivel_b(uintptr_t base);
uint32_t sincronizador_forma_n(uintptr_t base);

#endif
