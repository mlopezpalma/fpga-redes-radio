/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 48b-lora: Demodulador LoRa SF7. Igual en cualquier procesador: solo cambia la base. */
#ifndef LORA_RX_H
#define LORA_RX_H
#include <stdint.h>

#define LORA_RX_TAMANO 0x10u
#define LORA_RX_ID 0x48B00100u

/* ID: Identificador: 48B, versión 1.0 */
#define LORA_RX_ID_OFS 0x00u
#define LORA_RX_ID_RESET 0x48B00100u

/* SF: Factor de ensanchado: 2^SF muestras por símbolo */
#define LORA_RX_SF_OFS 0x04u
#define LORA_RX_SF_RESET 0x00000007u
#define LORA_RX_SF_VALOR_POS 0u
#define LORA_RX_SF_VALOR_MSK 0x000000FFu

/* ESTADO: Estado del flujo de salida */
#define LORA_RX_ESTADO_OFS 0x08u
#define LORA_RX_ESTADO_OCUPACION_POS 0u
#define LORA_RX_ESTADO_OCUPACION_MSK 0x0000001Fu
#define LORA_RX_ESTADO_DESB_POS 8u
#define LORA_RX_ESTADO_DESB_MSK 0x00000100u

/* acceso: base es la dirección del periférico para el procesador */
#define LORA_RX_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define LORA_RX_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define LORA_RX_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un lora_rx de esta versión; -1 si no */
int lora_rx_comprueba(uintptr_t base);
uint32_t lora_rx_sf_valor(uintptr_t base);
uint32_t lora_rx_estado_ocupacion(uintptr_t base);
uint32_t lora_rx_estado_desb(uintptr_t base);
void lora_rx_borra_estado_desb(uintptr_t base);

#endif
