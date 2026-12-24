/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "centroide.h"

int centroide_comprueba(uintptr_t base)
{
    return CENTROIDE_REG(base, CENTROIDE_ID_OFS) == CENTROIDE_ID ? 0 : -1;
}

uint32_t centroide_ctrl_irq_en(uintptr_t base)
{
    return CENTROIDE_CAMPO(CENTROIDE_REG(base, CENTROIDE_CTRL_OFS), CENTROIDE_CTRL_IRQ_EN);
}

void centroide_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = CENTROIDE_REG(base, CENTROIDE_CTRL_OFS);   /* un w1c a 1 se borraría */
    CENTROIDE_REG(base, CENTROIDE_CTRL_OFS) = (r & ~CENTROIDE_CTRL_IRQ_EN_MSK) | CENTROIDE_PON(CENTROIDE_CTRL_IRQ_EN, v);
}

uint32_t centroide_estado_imagen(uintptr_t base)
{
    return CENTROIDE_CAMPO(CENTROIDE_REG(base, CENTROIDE_ESTADO_OFS), CENTROIDE_ESTADO_IMAGEN);
}

void centroide_borra_estado_imagen(uintptr_t base)
{
    CENTROIDE_REG(base, CENTROIDE_ESTADO_OFS) = CENTROIDE_ESTADO_IMAGEN_MSK;
}

uint32_t centroide_estado_desb(uintptr_t base)
{
    return CENTROIDE_CAMPO(CENTROIDE_REG(base, CENTROIDE_ESTADO_OFS), CENTROIDE_ESTADO_DESB);
}

void centroide_borra_estado_desb(uintptr_t base)
{
    CENTROIDE_REG(base, CENTROIDE_ESTADO_OFS) = CENTROIDE_ESTADO_DESB_MSK;
}

uint32_t centroide_umbral_valor(uintptr_t base)
{
    return CENTROIDE_CAMPO(CENTROIDE_REG(base, CENTROIDE_UMBRAL_OFS), CENTROIDE_UMBRAL_VALOR);
}

void centroide_pon_umbral_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = CENTROIDE_REG(base, CENTROIDE_UMBRAL_OFS);   /* un w1c a 1 se borraría */
    CENTROIDE_REG(base, CENTROIDE_UMBRAL_OFS) = (r & ~CENTROIDE_UMBRAL_VALOR_MSK) | CENTROIDE_PON(CENTROIDE_UMBRAL_VALOR, v);
}

uint32_t centroide_tamano_ancho(uintptr_t base)
{
    return CENTROIDE_CAMPO(CENTROIDE_REG(base, CENTROIDE_TAMANO_OFS), CENTROIDE_TAMANO_ANCHO);
}

uint32_t centroide_tamano_alto(uintptr_t base)
{
    return CENTROIDE_CAMPO(CENTROIDE_REG(base, CENTROIDE_TAMANO_OFS), CENTROIDE_TAMANO_ALTO);
}
