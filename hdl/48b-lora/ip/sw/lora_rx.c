/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "lora_rx.h"

int lora_rx_comprueba(uintptr_t base)
{
    return LORA_RX_REG(base, LORA_RX_ID_OFS) == LORA_RX_ID ? 0 : -1;
}

uint32_t lora_rx_sf_valor(uintptr_t base)
{
    return LORA_RX_CAMPO(LORA_RX_REG(base, LORA_RX_SF_OFS), LORA_RX_SF_VALOR);
}

uint32_t lora_rx_estado_ocupacion(uintptr_t base)
{
    return LORA_RX_CAMPO(LORA_RX_REG(base, LORA_RX_ESTADO_OFS), LORA_RX_ESTADO_OCUPACION);
}

uint32_t lora_rx_estado_desb(uintptr_t base)
{
    return LORA_RX_CAMPO(LORA_RX_REG(base, LORA_RX_ESTADO_OFS), LORA_RX_ESTADO_DESB);
}

void lora_rx_borra_estado_desb(uintptr_t base)
{
    LORA_RX_REG(base, LORA_RX_ESTADO_OFS) = LORA_RX_ESTADO_DESB_MSK;
}
