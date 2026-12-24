/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "pdm_pcm.h"

int pdm_pcm_comprueba(uintptr_t base)
{
    return PDM_PCM_REG(base, PDM_PCM_ID_OFS) == PDM_PCM_ID ? 0 : -1;
}

uint32_t pdm_pcm_ctrl_en(uintptr_t base)
{
    return PDM_PCM_CAMPO(PDM_PCM_REG(base, PDM_PCM_CTRL_OFS), PDM_PCM_CTRL_EN);
}

void pdm_pcm_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = PDM_PCM_REG(base, PDM_PCM_CTRL_OFS);   /* un w1c a 1 se borraría */
    PDM_PCM_REG(base, PDM_PCM_CTRL_OFS) = (r & ~PDM_PCM_CTRL_EN_MSK) | PDM_PCM_PON(PDM_PCM_CTRL_EN, v);
}

uint32_t pdm_pcm_ctrl_irq_en(uintptr_t base)
{
    return PDM_PCM_CAMPO(PDM_PCM_REG(base, PDM_PCM_CTRL_OFS), PDM_PCM_CTRL_IRQ_EN);
}

void pdm_pcm_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = PDM_PCM_REG(base, PDM_PCM_CTRL_OFS);   /* un w1c a 1 se borraría */
    PDM_PCM_REG(base, PDM_PCM_CTRL_OFS) = (r & ~PDM_PCM_CTRL_IRQ_EN_MSK) | PDM_PCM_PON(PDM_PCM_CTRL_IRQ_EN, v);
}

uint32_t pdm_pcm_estado_desb(uintptr_t base)
{
    return PDM_PCM_CAMPO(PDM_PCM_REG(base, PDM_PCM_ESTADO_OFS), PDM_PCM_ESTADO_DESB);
}

void pdm_pcm_borra_estado_desb(uintptr_t base)
{
    PDM_PCM_REG(base, PDM_PCM_ESTADO_OFS) = PDM_PCM_ESTADO_DESB_MSK;
}

uint32_t pdm_pcm_estado_ocupacion(uintptr_t base)
{
    return PDM_PCM_CAMPO(PDM_PCM_REG(base, PDM_PCM_ESTADO_OFS), PDM_PCM_ESTADO_OCUPACION);
}

uint32_t pdm_pcm_diezmado_valor(uintptr_t base)
{
    return PDM_PCM_CAMPO(PDM_PCM_REG(base, PDM_PCM_DIEZMADO_OFS), PDM_PCM_DIEZMADO_VALOR);
}
