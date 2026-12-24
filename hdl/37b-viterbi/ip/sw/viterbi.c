/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "viterbi.h"

int viterbi_comprueba(uintptr_t base)
{
    return VITERBI_REG(base, VITERBI_ID_OFS) == VITERBI_ID ? 0 : -1;
}

void viterbi_dispara_ctrl_inicio(uintptr_t base)
{
    VITERBI_REG(base, VITERBI_CTRL_OFS) = VITERBI_CTRL_INICIO_MSK;
}

void viterbi_dispara_ctrl_fin(uintptr_t base)
{
    VITERBI_REG(base, VITERBI_CTRL_OFS) = VITERBI_CTRL_FIN_MSK;
}

uint32_t viterbi_estado_ocupado(uintptr_t base)
{
    return VITERBI_CAMPO(VITERBI_REG(base, VITERBI_ESTADO_OFS), VITERBI_ESTADO_OCUPADO);
}

uint32_t viterbi_estado_desb(uintptr_t base)
{
    return VITERBI_CAMPO(VITERBI_REG(base, VITERBI_ESTADO_OFS), VITERBI_ESTADO_DESB);
}

void viterbi_borra_estado_desb(uintptr_t base)
{
    VITERBI_REG(base, VITERBI_ESTADO_OFS) = VITERBI_ESTADO_DESB_MSK;
}

uint32_t viterbi_estado_ocupacion(uintptr_t base)
{
    return VITERBI_CAMPO(VITERBI_REG(base, VITERBI_ESTADO_OFS), VITERBI_ESTADO_OCUPACION);
}
