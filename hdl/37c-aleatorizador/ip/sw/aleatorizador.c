/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "aleatorizador.h"

int aleatorizador_comprueba(uintptr_t base)
{
    return ALEATORIZADOR_REG(base, ALEATORIZADOR_ID_OFS) == ALEATORIZADOR_ID ? 0 : -1;
}

uint32_t aleatorizador_ctrl_autosinc(uintptr_t base)
{
    return ALEATORIZADOR_CAMPO(ALEATORIZADOR_REG(base, ALEATORIZADOR_CTRL_OFS), ALEATORIZADOR_CTRL_AUTOSINC);
}

void aleatorizador_pon_ctrl_autosinc(uintptr_t base, uint32_t v)
{
    uint32_t r = ALEATORIZADOR_REG(base, ALEATORIZADOR_CTRL_OFS);   /* un w1c a 1 se borraría */
    ALEATORIZADOR_REG(base, ALEATORIZADOR_CTRL_OFS) = (r & ~ALEATORIZADOR_CTRL_AUTOSINC_MSK) | ALEATORIZADOR_PON(ALEATORIZADOR_CTRL_AUTOSINC, v);
}

uint32_t aleatorizador_ctrl_deshacer(uintptr_t base)
{
    return ALEATORIZADOR_CAMPO(ALEATORIZADOR_REG(base, ALEATORIZADOR_CTRL_OFS), ALEATORIZADOR_CTRL_DESHACER);
}

void aleatorizador_pon_ctrl_deshacer(uintptr_t base, uint32_t v)
{
    uint32_t r = ALEATORIZADOR_REG(base, ALEATORIZADOR_CTRL_OFS);   /* un w1c a 1 se borraría */
    ALEATORIZADOR_REG(base, ALEATORIZADOR_CTRL_OFS) = (r & ~ALEATORIZADOR_CTRL_DESHACER_MSK) | ALEATORIZADOR_PON(ALEATORIZADOR_CTRL_DESHACER, v);
}

void aleatorizador_dispara_ctrl_carga(uintptr_t base)
{
    ALEATORIZADOR_REG(base, ALEATORIZADOR_CTRL_OFS) = ALEATORIZADOR_CTRL_CARGA_MSK;
}

uint32_t aleatorizador_semilla_valor(uintptr_t base)
{
    return ALEATORIZADOR_CAMPO(ALEATORIZADOR_REG(base, ALEATORIZADOR_SEMILLA_OFS), ALEATORIZADOR_SEMILLA_VALOR);
}

void aleatorizador_pon_semilla_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = ALEATORIZADOR_REG(base, ALEATORIZADOR_SEMILLA_OFS);   /* un w1c a 1 se borraría */
    ALEATORIZADOR_REG(base, ALEATORIZADOR_SEMILLA_OFS) = (r & ~ALEATORIZADOR_SEMILLA_VALOR_MSK) | ALEATORIZADOR_PON(ALEATORIZADOR_SEMILLA_VALOR, v);
}

uint32_t aleatorizador_estado_ocupacion(uintptr_t base)
{
    return ALEATORIZADOR_CAMPO(ALEATORIZADOR_REG(base, ALEATORIZADOR_ESTADO_OFS), ALEATORIZADOR_ESTADO_OCUPACION);
}

uint32_t aleatorizador_estado_desb(uintptr_t base)
{
    return ALEATORIZADOR_CAMPO(ALEATORIZADOR_REG(base, ALEATORIZADOR_ESTADO_OFS), ALEATORIZADOR_ESTADO_DESB);
}

void aleatorizador_borra_estado_desb(uintptr_t base)
{
    ALEATORIZADOR_REG(base, ALEATORIZADOR_ESTADO_OFS) = ALEATORIZADOR_ESTADO_DESB_MSK;
}
