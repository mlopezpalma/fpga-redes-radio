/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 35a-udp: Emisor UDP por GMII. Igual en cualquier procesador: solo cambia la base. */
#ifndef UDP_TX_H
#define UDP_TX_H
#include <stdint.h>

#define UDP_TX_TAMANO 0x20u
#define UDP_TX_ID 0x35A00100u

/* ID: Identificador: 35A, versión 1.0 */
#define UDP_TX_ID_OFS 0x00u
#define UDP_TX_ID_RESET 0x35A00100u

/* CTRL: Control */
#define UDP_TX_CTRL_OFS 0x04u
#define UDP_TX_CTRL_ENVIA_POS 0u
#define UDP_TX_CTRL_ENVIA_MSK 0x00000001u
#define UDP_TX_CTRL_IRQ_EN_POS 1u
#define UDP_TX_CTRL_IRQ_EN_MSK 0x00000002u

/* ESTADO: Estado */
#define UDP_TX_ESTADO_OFS 0x08u
#define UDP_TX_ESTADO_OCUPADO_POS 0u
#define UDP_TX_ESTADO_OCUPADO_MSK 0x00000001u
#define UDP_TX_ESTADO_FIN_POS 1u
#define UDP_TX_ESTADO_FIN_MSK 0x00000002u

/* CARGA: Un byte de la carga: dirección, dato y ESCRIBE en la misma escritura */
#define UDP_TX_CARGA_OFS 0x0Cu
#define UDP_TX_CARGA_DATO_POS 0u
#define UDP_TX_CARGA_DATO_MSK 0x000000FFu
#define UDP_TX_CARGA_DIR_POS 8u
#define UDP_TX_CARGA_DIR_MSK 0x00003F00u
#define UDP_TX_CARGA_ESCRIBE_POS 16u
#define UDP_TX_CARGA_ESCRIBE_MSK 0x00010000u

/* LONGITUD: Bytes de carga por trama */
#define UDP_TX_LONGITUD_OFS 0x10u
#define UDP_TX_LONGITUD_RESET 0x00000040u
#define UDP_TX_LONGITUD_VALOR_POS 0u
#define UDP_TX_LONGITUD_VALOR_MSK 0x0000FFFFu

/* acceso: base es la dirección del periférico para el procesador */
#define UDP_TX_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define UDP_TX_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define UDP_TX_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un udp_tx de esta versión; -1 si no */
int udp_tx_comprueba(uintptr_t base);
void udp_tx_dispara_ctrl_envia(uintptr_t base);
uint32_t udp_tx_ctrl_irq_en(uintptr_t base);
void udp_tx_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t udp_tx_estado_ocupado(uintptr_t base);
uint32_t udp_tx_estado_fin(uintptr_t base);
void udp_tx_borra_estado_fin(uintptr_t base);
uint32_t udp_tx_carga_dato(uintptr_t base);
void udp_tx_pon_carga_dato(uintptr_t base, uint32_t v);
uint32_t udp_tx_carga_dir(uintptr_t base);
void udp_tx_pon_carga_dir(uintptr_t base, uint32_t v);
void udp_tx_dispara_carga_escribe(uintptr_t base);
uint32_t udp_tx_longitud_valor(uintptr_t base);

#endif
