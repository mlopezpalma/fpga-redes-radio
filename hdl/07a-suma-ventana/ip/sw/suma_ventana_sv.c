/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "suma_ventana_sv.h"

int suma_ventana_sv_comprueba(uintptr_t base)
{
    return SUMA_VENTANA_SV_REG(base, SUMA_VENTANA_SV_ID_OFS) == SUMA_VENTANA_SV_ID ? 0 : -1;
}

uint32_t suma_ventana_sv_forma_w(uintptr_t base)
{
    return SUMA_VENTANA_SV_CAMPO(SUMA_VENTANA_SV_REG(base, SUMA_VENTANA_SV_FORMA_OFS), SUMA_VENTANA_SV_FORMA_W);
}

uint32_t suma_ventana_sv_forma_n(uintptr_t base)
{
    return SUMA_VENTANA_SV_CAMPO(SUMA_VENTANA_SV_REG(base, SUMA_VENTANA_SV_FORMA_OFS), SUMA_VENTANA_SV_FORMA_N);
}

uint32_t suma_ventana_sv_forma_arq(uintptr_t base)
{
    return SUMA_VENTANA_SV_CAMPO(SUMA_VENTANA_SV_REG(base, SUMA_VENTANA_SV_FORMA_OFS), SUMA_VENTANA_SV_FORMA_ARQ);
}
