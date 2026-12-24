/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "demod_qpsk.h"

int demod_qpsk_comprueba(uintptr_t base)
{
    return DEMOD_QPSK_REG(base, DEMOD_QPSK_ID_OFS) == DEMOD_QPSK_ID ? 0 : -1;
}

uint32_t demod_qpsk_muestras_valor(uintptr_t base)
{
    return DEMOD_QPSK_CAMPO(DEMOD_QPSK_REG(base, DEMOD_QPSK_MUESTRAS_OFS), DEMOD_QPSK_MUESTRAS_VALOR);
}

uint32_t demod_qpsk_estado_ocupacion(uintptr_t base)
{
    return DEMOD_QPSK_CAMPO(DEMOD_QPSK_REG(base, DEMOD_QPSK_ESTADO_OFS), DEMOD_QPSK_ESTADO_OCUPACION);
}

uint32_t demod_qpsk_estado_desb(uintptr_t base)
{
    return DEMOD_QPSK_CAMPO(DEMOD_QPSK_REG(base, DEMOD_QPSK_ESTADO_OFS), DEMOD_QPSK_ESTADO_DESB);
}

void demod_qpsk_borra_estado_desb(uintptr_t base)
{
    DEMOD_QPSK_REG(base, DEMOD_QPSK_ESTADO_OFS) = DEMOD_QPSK_ESTADO_DESB_MSK;
}
