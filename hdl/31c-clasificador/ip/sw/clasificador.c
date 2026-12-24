/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "clasificador.h"

int clasificador_comprueba(uintptr_t base)
{
    return CLASIFICADOR_REG(base, CLASIFICADOR_ID_OFS) == CLASIFICADOR_ID ? 0 : -1;
}

uint32_t clasificador_ctrl_irq_en(uintptr_t base)
{
    return CLASIFICADOR_CAMPO(CLASIFICADOR_REG(base, CLASIFICADOR_CTRL_OFS), CLASIFICADOR_CTRL_IRQ_EN);
}

void clasificador_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = CLASIFICADOR_REG(base, CLASIFICADOR_CTRL_OFS);   /* un w1c a 1 se borraría */
    CLASIFICADOR_REG(base, CLASIFICADOR_CTRL_OFS) = (r & ~CLASIFICADOR_CTRL_IRQ_EN_MSK) | CLASIFICADOR_PON(CLASIFICADOR_CTRL_IRQ_EN, v);
}

uint32_t clasificador_estado_trama(uintptr_t base)
{
    return CLASIFICADOR_CAMPO(CLASIFICADOR_REG(base, CLASIFICADOR_ESTADO_OFS), CLASIFICADOR_ESTADO_TRAMA);
}

void clasificador_borra_estado_trama(uintptr_t base)
{
    CLASIFICADOR_REG(base, CLASIFICADOR_ESTADO_OFS) = CLASIFICADOR_ESTADO_TRAMA_MSK;
}

uint32_t clasificador_estado_desb(uintptr_t base)
{
    return CLASIFICADOR_CAMPO(CLASIFICADOR_REG(base, CLASIFICADOR_ESTADO_OFS), CLASIFICADOR_ESTADO_DESB);
}

void clasificador_borra_estado_desb(uintptr_t base)
{
    CLASIFICADOR_REG(base, CLASIFICADOR_ESTADO_OFS) = CLASIFICADOR_ESTADO_DESB_MSK;
}

uint32_t clasificador_clase_valor(uintptr_t base)
{
    return CLASIFICADOR_CAMPO(CLASIFICADOR_REG(base, CLASIFICADOR_CLASE_OFS), CLASIFICADOR_CLASE_VALOR);
}

uint32_t clasificador_punt_valor(uintptr_t base)
{
    return CLASIFICADOR_CAMPO(CLASIFICADOR_REG(base, CLASIFICADOR_PUNT_OFS), CLASIFICADOR_PUNT_VALOR);
}

uint32_t clasificador_rasgos_f0(uintptr_t base)
{
    return CLASIFICADOR_CAMPO(CLASIFICADOR_REG(base, CLASIFICADOR_RASGOS_OFS), CLASIFICADOR_RASGOS_F0);
}

uint32_t clasificador_rasgos_f1(uintptr_t base)
{
    return CLASIFICADOR_CAMPO(CLASIFICADOR_REG(base, CLASIFICADOR_RASGOS_OFS), CLASIFICADOR_RASGOS_F1);
}

uint32_t clasificador_rasgos_f2(uintptr_t base)
{
    return CLASIFICADOR_CAMPO(CLASIFICADOR_REG(base, CLASIFICADOR_RASGOS_OFS), CLASIFICADOR_RASGOS_F2);
}

uint32_t clasificador_rasgo3_valor(uintptr_t base)
{
    return CLASIFICADOR_CAMPO(CLASIFICADOR_REG(base, CLASIFICADOR_RASGO3_OFS), CLASIFICADOR_RASGO3_VALOR);
}

uint32_t clasificador_muestras_valor(uintptr_t base)
{
    return CLASIFICADOR_CAMPO(CLASIFICADOR_REG(base, CLASIFICADOR_MUESTRAS_OFS), CLASIFICADOR_MUESTRAS_VALOR);
}
