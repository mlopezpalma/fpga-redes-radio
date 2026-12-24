/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 48a-ofdm: Modulador OFDM de 64 subportadoras. Igual en cualquier procesador: solo cambia la base. */
#ifndef OFDM_TX_H
#define OFDM_TX_H
#include <stdint.h>

#define OFDM_TX_TAMANO 0x10u
#define OFDM_TX_ID 0x48A00100u

/* ID: Identificador: 48A, versión 1.0 */
#define OFDM_TX_ID_OFS 0x00u
#define OFDM_TX_ID_RESET 0x48A00100u

/* CTRL: Control */
#define OFDM_TX_CTRL_OFS 0x04u
#define OFDM_TX_CTRL_EN_POS 0u
#define OFDM_TX_CTRL_EN_MSK 0x00000001u

/* ESTADO: Estado de los flujos; los w1c se borran escribiendo 1 */
#define OFDM_TX_ESTADO_OFS 0x08u
#define OFDM_TX_ESTADO_SUBD_POS 0u
#define OFDM_TX_ESTADO_SUBD_MSK 0x00000001u
#define OFDM_TX_ESTADO_DESB_POS 1u
#define OFDM_TX_ESTADO_DESB_MSK 0x00000002u
#define OFDM_TX_ESTADO_OCUPACION_POS 8u
#define OFDM_TX_ESTADO_OCUPACION_MSK 0x00007F00u

/* acceso: base es la dirección del periférico para el procesador */
#define OFDM_TX_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define OFDM_TX_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define OFDM_TX_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un ofdm_tx de esta versión; -1 si no */
int ofdm_tx_comprueba(uintptr_t base);
uint32_t ofdm_tx_ctrl_en(uintptr_t base);
void ofdm_tx_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t ofdm_tx_estado_subd(uintptr_t base);
void ofdm_tx_borra_estado_subd(uintptr_t base);
uint32_t ofdm_tx_estado_desb(uintptr_t base);
void ofdm_tx_borra_estado_desb(uintptr_t base);
uint32_t ofdm_tx_estado_ocupacion(uintptr_t base);

#endif
