/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "alineador.h"

int alineador_comprueba(uintptr_t base)
{
    return ALINEADOR_REG(base, ALINEADOR_ID_OFS) == ALINEADOR_ID ? 0 : -1;
}

uint32_t alineador_estado_bloqueado(uintptr_t base)
{
    return ALINEADOR_CAMPO(ALINEADOR_REG(base, ALINEADOR_ESTADO_OFS), ALINEADOR_ESTADO_BLOQUEADO);
}

uint32_t alineador_estado_desfase(uintptr_t base)
{
    return ALINEADOR_CAMPO(ALINEADOR_REG(base, ALINEADOR_ESTADO_OFS), ALINEADOR_ESTADO_DESFASE);
}
