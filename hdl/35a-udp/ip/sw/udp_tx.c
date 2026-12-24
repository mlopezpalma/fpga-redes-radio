/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "udp_tx.h"

int udp_tx_comprueba(uintptr_t base)
{
    return UDP_TX_REG(base, UDP_TX_ID_OFS) == UDP_TX_ID ? 0 : -1;
}

void udp_tx_dispara_ctrl_envia(uintptr_t base)
{
    UDP_TX_REG(base, UDP_TX_CTRL_OFS) = UDP_TX_CTRL_ENVIA_MSK;
}

uint32_t udp_tx_ctrl_irq_en(uintptr_t base)
{
    return UDP_TX_CAMPO(UDP_TX_REG(base, UDP_TX_CTRL_OFS), UDP_TX_CTRL_IRQ_EN);
}

void udp_tx_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = UDP_TX_REG(base, UDP_TX_CTRL_OFS);   /* un w1c a 1 se borraría */
    UDP_TX_REG(base, UDP_TX_CTRL_OFS) = (r & ~UDP_TX_CTRL_IRQ_EN_MSK) | UDP_TX_PON(UDP_TX_CTRL_IRQ_EN, v);
}

uint32_t udp_tx_estado_ocupado(uintptr_t base)
{
    return UDP_TX_CAMPO(UDP_TX_REG(base, UDP_TX_ESTADO_OFS), UDP_TX_ESTADO_OCUPADO);
}

uint32_t udp_tx_estado_fin(uintptr_t base)
{
    return UDP_TX_CAMPO(UDP_TX_REG(base, UDP_TX_ESTADO_OFS), UDP_TX_ESTADO_FIN);
}

void udp_tx_borra_estado_fin(uintptr_t base)
{
    UDP_TX_REG(base, UDP_TX_ESTADO_OFS) = UDP_TX_ESTADO_FIN_MSK;
}

uint32_t udp_tx_carga_dato(uintptr_t base)
{
    return UDP_TX_CAMPO(UDP_TX_REG(base, UDP_TX_CARGA_OFS), UDP_TX_CARGA_DATO);
}

void udp_tx_pon_carga_dato(uintptr_t base, uint32_t v)
{
    uint32_t r = UDP_TX_REG(base, UDP_TX_CARGA_OFS);   /* un w1c a 1 se borraría */
    UDP_TX_REG(base, UDP_TX_CARGA_OFS) = (r & ~UDP_TX_CARGA_DATO_MSK) | UDP_TX_PON(UDP_TX_CARGA_DATO, v);
}

uint32_t udp_tx_carga_dir(uintptr_t base)
{
    return UDP_TX_CAMPO(UDP_TX_REG(base, UDP_TX_CARGA_OFS), UDP_TX_CARGA_DIR);
}

void udp_tx_pon_carga_dir(uintptr_t base, uint32_t v)
{
    uint32_t r = UDP_TX_REG(base, UDP_TX_CARGA_OFS);   /* un w1c a 1 se borraría */
    UDP_TX_REG(base, UDP_TX_CARGA_OFS) = (r & ~UDP_TX_CARGA_DIR_MSK) | UDP_TX_PON(UDP_TX_CARGA_DIR, v);
}

void udp_tx_dispara_carga_escribe(uintptr_t base)
{
    UDP_TX_REG(base, UDP_TX_CARGA_OFS) = UDP_TX_CARGA_ESCRIBE_MSK;
}

uint32_t udp_tx_longitud_valor(uintptr_t base)
{
    return UDP_TX_CAMPO(UDP_TX_REG(base, UDP_TX_LONGITUD_OFS), UDP_TX_LONGITUD_VALOR);
}
