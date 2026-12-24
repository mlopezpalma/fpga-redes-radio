/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "histograma.h"

int histograma_comprueba(uintptr_t base)
{
    return HISTOGRAMA_REG(base, HISTOGRAMA_ID_OFS) == HISTOGRAMA_ID ? 0 : -1;
}

uint32_t histograma_ctrl_en(uintptr_t base)
{
    return HISTOGRAMA_CAMPO(HISTOGRAMA_REG(base, HISTOGRAMA_CTRL_OFS), HISTOGRAMA_CTRL_EN);
}

void histograma_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = HISTOGRAMA_REG(base, HISTOGRAMA_CTRL_OFS);   /* un w1c a 1 se borraría */
    HISTOGRAMA_REG(base, HISTOGRAMA_CTRL_OFS) = (r & ~HISTOGRAMA_CTRL_EN_MSK) | HISTOGRAMA_PON(HISTOGRAMA_CTRL_EN, v);
}

uint32_t histograma_estado_listo(uintptr_t base)
{
    return HISTOGRAMA_CAMPO(HISTOGRAMA_REG(base, HISTOGRAMA_ESTADO_OFS), HISTOGRAMA_ESTADO_LISTO);
}

uint32_t histograma_casillas_valor(uintptr_t base)
{
    return HISTOGRAMA_CAMPO(HISTOGRAMA_REG(base, HISTOGRAMA_CASILLAS_OFS), HISTOGRAMA_CASILLAS_VALOR);
}

uint32_t histograma_dir_valor(uintptr_t base)
{
    return HISTOGRAMA_CAMPO(HISTOGRAMA_REG(base, HISTOGRAMA_DIR_OFS), HISTOGRAMA_DIR_VALOR);
}

void histograma_pon_dir_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = HISTOGRAMA_REG(base, HISTOGRAMA_DIR_OFS);   /* un w1c a 1 se borraría */
    HISTOGRAMA_REG(base, HISTOGRAMA_DIR_OFS) = (r & ~HISTOGRAMA_DIR_VALOR_MSK) | HISTOGRAMA_PON(HISTOGRAMA_DIR_VALOR, v);
}

uint32_t histograma_cuenta_valor(uintptr_t base)
{
    return HISTOGRAMA_CAMPO(HISTOGRAMA_REG(base, HISTOGRAMA_CUENTA_OFS), HISTOGRAMA_CUENTA_VALOR);
}
