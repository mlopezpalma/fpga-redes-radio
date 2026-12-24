/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 15a-histograma: Histograma de 1024 casillas. Igual en cualquier procesador: solo cambia la base. */
#ifndef HISTOGRAMA_H
#define HISTOGRAMA_H
#include <stdint.h>

#define HISTOGRAMA_TAMANO 0x20u
#define HISTOGRAMA_ID 0x15A00100u

/* ID: Identificador: 15A, versión 1.0 */
#define HISTOGRAMA_ID_OFS 0x00u
#define HISTOGRAMA_ID_RESET 0x15A00100u

/* CTRL: Control */
#define HISTOGRAMA_CTRL_OFS 0x04u
#define HISTOGRAMA_CTRL_RESET 0x00000001u
#define HISTOGRAMA_CTRL_EN_POS 0u
#define HISTOGRAMA_CTRL_EN_MSK 0x00000001u

/* ESTADO: Estado */
#define HISTOGRAMA_ESTADO_OFS 0x08u
#define HISTOGRAMA_ESTADO_LISTO_POS 0u
#define HISTOGRAMA_ESTADO_LISTO_MSK 0x00000001u

/* CASILLAS: Casillas del histograma (2^B) */
#define HISTOGRAMA_CASILLAS_OFS 0x0Cu
#define HISTOGRAMA_CASILLAS_RESET 0x00000400u
#define HISTOGRAMA_CASILLAS_VALOR_POS 0u
#define HISTOGRAMA_CASILLAS_VALOR_MSK 0x0000FFFFu

/* DIR: Casilla que se lee en CUENTA (con el flujo parado) */
#define HISTOGRAMA_DIR_OFS 0x10u
#define HISTOGRAMA_DIR_VALOR_POS 0u
#define HISTOGRAMA_DIR_VALOR_MSK 0x000003FFu

/* CUENTA: Cuenta de la casilla DIR, dos ciclos después */
#define HISTOGRAMA_CUENTA_OFS 0x14u
#define HISTOGRAMA_CUENTA_VALOR_POS 0u
#define HISTOGRAMA_CUENTA_VALOR_MSK 0x0003FFFFu

/* acceso: base es la dirección del periférico para el procesador */
#define HISTOGRAMA_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define HISTOGRAMA_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define HISTOGRAMA_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un histograma de esta versión; -1 si no */
int histograma_comprueba(uintptr_t base);
uint32_t histograma_ctrl_en(uintptr_t base);
void histograma_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t histograma_estado_listo(uintptr_t base);
uint32_t histograma_casillas_valor(uintptr_t base);
uint32_t histograma_dir_valor(uintptr_t base);
void histograma_pon_dir_valor(uintptr_t base, uint32_t v);
uint32_t histograma_cuenta_valor(uintptr_t base);

#endif
