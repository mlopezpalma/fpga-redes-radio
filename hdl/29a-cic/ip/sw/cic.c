/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "cic.h"

int cic_comprueba(uintptr_t base)
{
    return CIC_REG(base, CIC_ID_OFS) == CIC_ID ? 0 : -1;
}

uint32_t cic_forma_r(uintptr_t base)
{
    return CIC_CAMPO(CIC_REG(base, CIC_FORMA_OFS), CIC_FORMA_R);
}

uint32_t cic_forma_n(uintptr_t base)
{
    return CIC_CAMPO(CIC_REG(base, CIC_FORMA_OFS), CIC_FORMA_N);
}

uint32_t cic_forma_m(uintptr_t base)
{
    return CIC_CAMPO(CIC_REG(base, CIC_FORMA_OFS), CIC_FORMA_M);
}

uint32_t cic_estado_ocupacion(uintptr_t base)
{
    return CIC_CAMPO(CIC_REG(base, CIC_ESTADO_OFS), CIC_ESTADO_OCUPACION);
}
