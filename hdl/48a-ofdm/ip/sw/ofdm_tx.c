/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "ofdm_tx.h"

int ofdm_tx_comprueba(uintptr_t base)
{
    return OFDM_TX_REG(base, OFDM_TX_ID_OFS) == OFDM_TX_ID ? 0 : -1;
}

uint32_t ofdm_tx_ctrl_en(uintptr_t base)
{
    return OFDM_TX_CAMPO(OFDM_TX_REG(base, OFDM_TX_CTRL_OFS), OFDM_TX_CTRL_EN);
}

void ofdm_tx_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = OFDM_TX_REG(base, OFDM_TX_CTRL_OFS);   /* un w1c a 1 se borraría */
    OFDM_TX_REG(base, OFDM_TX_CTRL_OFS) = (r & ~OFDM_TX_CTRL_EN_MSK) | OFDM_TX_PON(OFDM_TX_CTRL_EN, v);
}

uint32_t ofdm_tx_estado_subd(uintptr_t base)
{
    return OFDM_TX_CAMPO(OFDM_TX_REG(base, OFDM_TX_ESTADO_OFS), OFDM_TX_ESTADO_SUBD);
}

void ofdm_tx_borra_estado_subd(uintptr_t base)
{
    OFDM_TX_REG(base, OFDM_TX_ESTADO_OFS) = OFDM_TX_ESTADO_SUBD_MSK;
}

uint32_t ofdm_tx_estado_desb(uintptr_t base)
{
    return OFDM_TX_CAMPO(OFDM_TX_REG(base, OFDM_TX_ESTADO_OFS), OFDM_TX_ESTADO_DESB);
}

void ofdm_tx_borra_estado_desb(uintptr_t base)
{
    OFDM_TX_REG(base, OFDM_TX_ESTADO_OFS) = OFDM_TX_ESTADO_DESB_MSK;
}

uint32_t ofdm_tx_estado_ocupacion(uintptr_t base)
{
    return OFDM_TX_CAMPO(OFDM_TX_REG(base, OFDM_TX_ESTADO_OFS), OFDM_TX_ESTADO_OCUPACION);
}
