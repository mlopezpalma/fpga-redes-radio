/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "udp_rgmii.h"

int udp_rgmii_comprueba(uintptr_t base)
{
    return UDP_RGMII_REG(base, UDP_RGMII_ID_OFS) == UDP_RGMII_ID ? 0 : -1;
}

void udp_rgmii_dispara_ctrl_envia(uintptr_t base)
{
    UDP_RGMII_REG(base, UDP_RGMII_CTRL_OFS) = UDP_RGMII_CTRL_ENVIA_MSK;
}

uint32_t udp_rgmii_ctrl_irq_en(uintptr_t base)
{
    return UDP_RGMII_CAMPO(UDP_RGMII_REG(base, UDP_RGMII_CTRL_OFS), UDP_RGMII_CTRL_IRQ_EN);
}

void udp_rgmii_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = UDP_RGMII_REG(base, UDP_RGMII_CTRL_OFS);   /* un w1c a 1 se borraría */
    UDP_RGMII_REG(base, UDP_RGMII_CTRL_OFS) = (r & ~UDP_RGMII_CTRL_IRQ_EN_MSK) | UDP_RGMII_PON(UDP_RGMII_CTRL_IRQ_EN, v);
}

uint32_t udp_rgmii_estado_ocupado(uintptr_t base)
{
    return UDP_RGMII_CAMPO(UDP_RGMII_REG(base, UDP_RGMII_ESTADO_OFS), UDP_RGMII_ESTADO_OCUPADO);
}

uint32_t udp_rgmii_estado_fin(uintptr_t base)
{
    return UDP_RGMII_CAMPO(UDP_RGMII_REG(base, UDP_RGMII_ESTADO_OFS), UDP_RGMII_ESTADO_FIN);
}

void udp_rgmii_borra_estado_fin(uintptr_t base)
{
    UDP_RGMII_REG(base, UDP_RGMII_ESTADO_OFS) = UDP_RGMII_ESTADO_FIN_MSK;
}

uint32_t udp_rgmii_carga_dato(uintptr_t base)
{
    return UDP_RGMII_CAMPO(UDP_RGMII_REG(base, UDP_RGMII_CARGA_OFS), UDP_RGMII_CARGA_DATO);
}

void udp_rgmii_pon_carga_dato(uintptr_t base, uint32_t v)
{
    uint32_t r = UDP_RGMII_REG(base, UDP_RGMII_CARGA_OFS);   /* un w1c a 1 se borraría */
    UDP_RGMII_REG(base, UDP_RGMII_CARGA_OFS) = (r & ~UDP_RGMII_CARGA_DATO_MSK) | UDP_RGMII_PON(UDP_RGMII_CARGA_DATO, v);
}

uint32_t udp_rgmii_carga_dir(uintptr_t base)
{
    return UDP_RGMII_CAMPO(UDP_RGMII_REG(base, UDP_RGMII_CARGA_OFS), UDP_RGMII_CARGA_DIR);
}

void udp_rgmii_pon_carga_dir(uintptr_t base, uint32_t v)
{
    uint32_t r = UDP_RGMII_REG(base, UDP_RGMII_CARGA_OFS);   /* un w1c a 1 se borraría */
    UDP_RGMII_REG(base, UDP_RGMII_CARGA_OFS) = (r & ~UDP_RGMII_CARGA_DIR_MSK) | UDP_RGMII_PON(UDP_RGMII_CARGA_DIR, v);
}

void udp_rgmii_dispara_carga_escribe(uintptr_t base)
{
    UDP_RGMII_REG(base, UDP_RGMII_CARGA_OFS) = UDP_RGMII_CARGA_ESCRIBE_MSK;
}

uint32_t udp_rgmii_longitud_valor(uintptr_t base)
{
    return UDP_RGMII_CAMPO(UDP_RGMII_REG(base, UDP_RGMII_LONGITUD_OFS), UDP_RGMII_LONGITUD_VALOR);
}
