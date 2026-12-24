/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "kalman.h"

int kalman_comprueba(uintptr_t base)
{
    return KALMAN_REG(base, KALMAN_ID_OFS) == KALMAN_ID ? 0 : -1;
}

uint32_t kalman_k0_valor(uintptr_t base)
{
    return KALMAN_CAMPO(KALMAN_REG(base, KALMAN_K0_OFS), KALMAN_K0_VALOR);
}

uint32_t kalman_estado_ocupacion(uintptr_t base)
{
    return KALMAN_CAMPO(KALMAN_REG(base, KALMAN_ESTADO_OFS), KALMAN_ESTADO_OCUPACION);
}

uint32_t kalman_estado_desb(uintptr_t base)
{
    return KALMAN_CAMPO(KALMAN_REG(base, KALMAN_ESTADO_OFS), KALMAN_ESTADO_DESB);
}

void kalman_borra_estado_desb(uintptr_t base)
{
    KALMAN_REG(base, KALMAN_ESTADO_OFS) = KALMAN_ESTADO_DESB_MSK;
}

uint32_t kalman_estado_anom(uintptr_t base)
{
    return KALMAN_CAMPO(KALMAN_REG(base, KALMAN_ESTADO_OFS), KALMAN_ESTADO_ANOM);
}

void kalman_borra_estado_anom(uintptr_t base)
{
    KALMAN_REG(base, KALMAN_ESTADO_OFS) = KALMAN_ESTADO_ANOM_MSK;
}
