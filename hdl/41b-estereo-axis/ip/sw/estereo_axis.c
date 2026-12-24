/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "estereo_axis.h"

int estereo_axis_comprueba(uintptr_t base)
{
    return ESTEREO_AXIS_REG(base, ESTEREO_AXIS_ID_OFS) == ESTEREO_AXIS_ID ? 0 : -1;
}

void estereo_axis_dispara_ctrl_reinicio(uintptr_t base)
{
    ESTEREO_AXIS_REG(base, ESTEREO_AXIS_CTRL_OFS) = ESTEREO_AXIS_CTRL_REINICIO_MSK;
}

uint32_t estereo_axis_imagenes_valor(uintptr_t base)
{
    return ESTEREO_AXIS_REG(base, ESTEREO_AXIS_IMAGENES_OFS);
}

uint32_t estereo_axis_paradas_valor(uintptr_t base)
{
    return ESTEREO_AXIS_REG(base, ESTEREO_AXIS_PARADAS_OFS);
}

uint32_t estereo_axis_esperas_valor(uintptr_t base)
{
    return ESTEREO_AXIS_REG(base, ESTEREO_AXIS_ESPERAS_OFS);
}

uint32_t estereo_axis_geometria_valor(uintptr_t base)
{
    return ESTEREO_AXIS_REG(base, ESTEREO_AXIS_GEOMETRIA_OFS);
}

uint32_t estereo_axis_disparidades_valor(uintptr_t base)
{
    return ESTEREO_AXIS_REG(base, ESTEREO_AXIS_DISPARIDADES_OFS);
}
