/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "crc.h"

int crc_comprueba(uintptr_t base)
{
    return CRC_REG(base, CRC_ID_OFS) == CRC_ID ? 0 : -1;
}

void crc_dispara_ctrl_inicio(uintptr_t base)
{
    CRC_REG(base, CRC_CTRL_OFS) = CRC_CTRL_INICIO_MSK;
}

uint32_t crc_crc_valor(uintptr_t base)
{
    return CRC_REG(base, CRC_CRC_OFS);
}

uint32_t crc_estado_residuo_ok(uintptr_t base)
{
    return CRC_CAMPO(CRC_REG(base, CRC_ESTADO_OFS), CRC_ESTADO_RESIDUO_OK);
}
