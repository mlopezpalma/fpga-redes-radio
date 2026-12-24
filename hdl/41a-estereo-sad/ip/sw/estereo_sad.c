/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "estereo_sad.h"

int estereo_sad_comprueba(uintptr_t base)
{
    return ESTEREO_SAD_REG(base, ESTEREO_SAD_ID_OFS) == ESTEREO_SAD_ID ? 0 : -1;
}

uint32_t estereo_sad_geometria_valor(uintptr_t base)
{
    return ESTEREO_SAD_REG(base, ESTEREO_SAD_GEOMETRIA_OFS);
}

uint32_t estereo_sad_estado_ocupacion(uintptr_t base)
{
    return ESTEREO_SAD_CAMPO(ESTEREO_SAD_REG(base, ESTEREO_SAD_ESTADO_OFS), ESTEREO_SAD_ESTADO_OCUPACION);
}

uint32_t estereo_sad_estado_desb(uintptr_t base)
{
    return ESTEREO_SAD_CAMPO(ESTEREO_SAD_REG(base, ESTEREO_SAD_ESTADO_OFS), ESTEREO_SAD_ESTADO_DESB);
}

void estereo_sad_borra_estado_desb(uintptr_t base)
{
    ESTEREO_SAD_REG(base, ESTEREO_SAD_ESTADO_OFS) = ESTEREO_SAD_ESTADO_DESB_MSK;
}
