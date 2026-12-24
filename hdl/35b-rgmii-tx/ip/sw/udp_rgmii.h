/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 35b-rgmii-tx: Emisor UDP por RGMII. Igual en cualquier procesador: solo cambia la base. */
#ifndef UDP_RGMII_H
#define UDP_RGMII_H
#include <stdint.h>

#define UDP_RGMII_TAMANO 0x20u
#define UDP_RGMII_ID 0x35B00100u

/* ID: Identificador: 35B, versión 1.0 */
#define UDP_RGMII_ID_OFS 0x00u
#define UDP_RGMII_ID_RESET 0x35B00100u

/* CTRL: Control */
#define UDP_RGMII_CTRL_OFS 0x04u
#define UDP_RGMII_CTRL_ENVIA_POS 0u
#define UDP_RGMII_CTRL_ENVIA_MSK 0x00000001u
#define UDP_RGMII_CTRL_IRQ_EN_POS 1u
#define UDP_RGMII_CTRL_IRQ_EN_MSK 0x00000002u

/* ESTADO: Estado */
#define UDP_RGMII_ESTADO_OFS 0x08u
#define UDP_RGMII_ESTADO_OCUPADO_POS 0u
#define UDP_RGMII_ESTADO_OCUPADO_MSK 0x00000001u
#define UDP_RGMII_ESTADO_FIN_POS 1u
#define UDP_RGMII_ESTADO_FIN_MSK 0x00000002u

/* CARGA: Un byte de la carga: dirección, dato y ESCRIBE en la misma escritura */
#define UDP_RGMII_CARGA_OFS 0x0Cu
#define UDP_RGMII_CARGA_DATO_POS 0u
#define UDP_RGMII_CARGA_DATO_MSK 0x000000FFu
#define UDP_RGMII_CARGA_DIR_POS 8u
#define UDP_RGMII_CARGA_DIR_MSK 0x00003F00u
#define UDP_RGMII_CARGA_ESCRIBE_POS 16u
#define UDP_RGMII_CARGA_ESCRIBE_MSK 0x00010000u

/* LONGITUD: Bytes de carga por trama */
#define UDP_RGMII_LONGITUD_OFS 0x10u
#define UDP_RGMII_LONGITUD_RESET 0x00000040u
#define UDP_RGMII_LONGITUD_VALOR_POS 0u
#define UDP_RGMII_LONGITUD_VALOR_MSK 0x0000FFFFu

/* acceso: base es la dirección del periférico para el procesador */
#define UDP_RGMII_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define UDP_RGMII_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define UDP_RGMII_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un udp_rgmii de esta versión; -1 si no */
int udp_rgmii_comprueba(uintptr_t base);
void udp_rgmii_dispara_ctrl_envia(uintptr_t base);
uint32_t udp_rgmii_ctrl_irq_en(uintptr_t base);
void udp_rgmii_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t udp_rgmii_estado_ocupado(uintptr_t base);
uint32_t udp_rgmii_estado_fin(uintptr_t base);
void udp_rgmii_borra_estado_fin(uintptr_t base);
uint32_t udp_rgmii_carga_dato(uintptr_t base);
void udp_rgmii_pon_carga_dato(uintptr_t base, uint32_t v);
uint32_t udp_rgmii_carga_dir(uintptr_t base);
void udp_rgmii_pon_carga_dir(uintptr_t base, uint32_t v);
void udp_rgmii_dispara_carga_escribe(uintptr_t base);
uint32_t udp_rgmii_longitud_valor(uintptr_t base);

#endif
