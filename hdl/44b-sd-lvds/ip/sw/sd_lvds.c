/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "sd_lvds.h"

int sd_lvds_comprueba(uintptr_t base)
{
    return SD_LVDS_REG(base, SD_LVDS_ID_OFS) == SD_LVDS_ID ? 0 : -1;
}

uint32_t sd_lvds_diezmado_valor(uintptr_t base)
{
    return SD_LVDS_CAMPO(SD_LVDS_REG(base, SD_LVDS_DIEZMADO_OFS), SD_LVDS_DIEZMADO_VALOR);
}

uint32_t sd_lvds_estado_ocupacion(uintptr_t base)
{
    return SD_LVDS_CAMPO(SD_LVDS_REG(base, SD_LVDS_ESTADO_OFS), SD_LVDS_ESTADO_OCUPACION);
}

uint32_t sd_lvds_estado_desb(uintptr_t base)
{
    return SD_LVDS_CAMPO(SD_LVDS_REG(base, SD_LVDS_ESTADO_OFS), SD_LVDS_ESTADO_DESB);
}

void sd_lvds_borra_estado_desb(uintptr_t base)
{
    SD_LVDS_REG(base, SD_LVDS_ESTADO_OFS) = SD_LVDS_ESTADO_DESB_MSK;
}
