/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "adc_paralelo.h"

int adc_paralelo_comprueba(uintptr_t base)
{
    return ADC_PARALELO_REG(base, ADC_PARALELO_ID_OFS) == ADC_PARALELO_ID ? 0 : -1;
}

uint32_t adc_paralelo_ctrl_en(uintptr_t base)
{
    return ADC_PARALELO_CAMPO(ADC_PARALELO_REG(base, ADC_PARALELO_CTRL_OFS), ADC_PARALELO_CTRL_EN);
}

void adc_paralelo_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = ADC_PARALELO_REG(base, ADC_PARALELO_CTRL_OFS);   /* un w1c a 1 se borraría */
    ADC_PARALELO_REG(base, ADC_PARALELO_CTRL_OFS) = (r & ~ADC_PARALELO_CTRL_EN_MSK) | ADC_PARALELO_PON(ADC_PARALELO_CTRL_EN, v);
}

uint32_t adc_paralelo_ctrl_irq_en(uintptr_t base)
{
    return ADC_PARALELO_CAMPO(ADC_PARALELO_REG(base, ADC_PARALELO_CTRL_OFS), ADC_PARALELO_CTRL_IRQ_EN);
}

void adc_paralelo_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = ADC_PARALELO_REG(base, ADC_PARALELO_CTRL_OFS);   /* un w1c a 1 se borraría */
    ADC_PARALELO_REG(base, ADC_PARALELO_CTRL_OFS) = (r & ~ADC_PARALELO_CTRL_IRQ_EN_MSK) | ADC_PARALELO_PON(ADC_PARALELO_CTRL_IRQ_EN, v);
}

uint32_t adc_paralelo_estado_desb(uintptr_t base)
{
    return ADC_PARALELO_CAMPO(ADC_PARALELO_REG(base, ADC_PARALELO_ESTADO_OFS), ADC_PARALELO_ESTADO_DESB);
}

void adc_paralelo_borra_estado_desb(uintptr_t base)
{
    ADC_PARALELO_REG(base, ADC_PARALELO_ESTADO_OFS) = ADC_PARALELO_ESTADO_DESB_MSK;
}

uint32_t adc_paralelo_estado_desb_suma(uintptr_t base)
{
    return ADC_PARALELO_CAMPO(ADC_PARALELO_REG(base, ADC_PARALELO_ESTADO_OFS), ADC_PARALELO_ESTADO_DESB_SUMA);
}

void adc_paralelo_borra_estado_desb_suma(uintptr_t base)
{
    ADC_PARALELO_REG(base, ADC_PARALELO_ESTADO_OFS) = ADC_PARALELO_ESTADO_DESB_SUMA_MSK;
}

uint32_t adc_paralelo_recortes_valor(uintptr_t base)
{
    return ADC_PARALELO_CAMPO(ADC_PARALELO_REG(base, ADC_PARALELO_RECORTES_OFS), ADC_PARALELO_RECORTES_VALOR);
}
