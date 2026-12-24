/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "mac.h"

int mac_comprueba(uintptr_t base)
{
    return MAC_REG(base, MAC_ID_OFS) == MAC_ID ? 0 : -1;
}

uint32_t mac_forma_wa(uintptr_t base)
{
    return MAC_CAMPO(MAC_REG(base, MAC_FORMA_OFS), MAC_FORMA_WA);
}

uint32_t mac_forma_wb(uintptr_t base)
{
    return MAC_CAMPO(MAC_REG(base, MAC_FORMA_OFS), MAC_FORMA_WB);
}

uint32_t mac_forma_wacc(uintptr_t base)
{
    return MAC_CAMPO(MAC_REG(base, MAC_FORMA_OFS), MAC_FORMA_WACC);
}

uint32_t mac_estado_ocupacion(uintptr_t base)
{
    return MAC_CAMPO(MAC_REG(base, MAC_ESTADO_OFS), MAC_ESTADO_OCUPACION);
}
