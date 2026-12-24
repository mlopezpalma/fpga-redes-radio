/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "conmutador.h"

int conmutador_comprueba(uintptr_t base)
{
    return CONMUTADOR_REG(base, CONMUTADOR_ID_OFS) == CONMUTADOR_ID ? 0 : -1;
}

uint32_t conmutador_ctrl_compartido(uintptr_t base)
{
    return CONMUTADOR_CAMPO(CONMUTADOR_REG(base, CONMUTADOR_CTRL_OFS), CONMUTADOR_CTRL_COMPARTIDO);
}

void conmutador_pon_ctrl_compartido(uintptr_t base, uint32_t v)
{
    uint32_t r = CONMUTADOR_REG(base, CONMUTADOR_CTRL_OFS);   /* un w1c a 1 se borraría */
    CONMUTADOR_REG(base, CONMUTADOR_CTRL_OFS) = (r & ~CONMUTADOR_CTRL_COMPARTIDO_MSK) | CONMUTADOR_PON(CONMUTADOR_CTRL_COMPARTIDO, v);
}

uint32_t conmutador_ctrl_fija(uintptr_t base)
{
    return CONMUTADOR_CAMPO(CONMUTADOR_REG(base, CONMUTADOR_CTRL_OFS), CONMUTADOR_CTRL_FIJA);
}

void conmutador_pon_ctrl_fija(uintptr_t base, uint32_t v)
{
    uint32_t r = CONMUTADOR_REG(base, CONMUTADOR_CTRL_OFS);   /* un w1c a 1 se borraría */
    CONMUTADOR_REG(base, CONMUTADOR_CTRL_OFS) = (r & ~CONMUTADOR_CTRL_FIJA_MSK) | CONMUTADOR_PON(CONMUTADOR_CTRL_FIJA, v);
}
