/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "sincronizador.h"

int sincronizador_comprueba(uintptr_t base)
{
    return SINCRONIZADOR_REG(base, SINCRONIZADOR_ID_OFS) == SINCRONIZADOR_ID ? 0 : -1;
}

uint32_t sincronizador_ctrl_nivel(uintptr_t base)
{
    return SINCRONIZADOR_CAMPO(SINCRONIZADOR_REG(base, SINCRONIZADOR_CTRL_OFS), SINCRONIZADOR_CTRL_NIVEL);
}

void sincronizador_pon_ctrl_nivel(uintptr_t base, uint32_t v)
{
    uint32_t r = SINCRONIZADOR_REG(base, SINCRONIZADOR_CTRL_OFS);   /* un w1c a 1 se borraría */
    SINCRONIZADOR_REG(base, SINCRONIZADOR_CTRL_OFS) = (r & ~SINCRONIZADOR_CTRL_NIVEL_MSK) | SINCRONIZADOR_PON(SINCRONIZADOR_CTRL_NIVEL, v);
}

void sincronizador_dispara_ctrl_pulso(uintptr_t base)
{
    SINCRONIZADOR_REG(base, SINCRONIZADOR_CTRL_OFS) = SINCRONIZADOR_CTRL_PULSO_MSK;
}

uint32_t sincronizador_estado_ocupado(uintptr_t base)
{
    return SINCRONIZADOR_CAMPO(SINCRONIZADOR_REG(base, SINCRONIZADOR_ESTADO_OFS), SINCRONIZADOR_ESTADO_OCUPADO);
}

uint32_t sincronizador_estado_nivel_b(uintptr_t base)
{
    return SINCRONIZADOR_CAMPO(SINCRONIZADOR_REG(base, SINCRONIZADOR_ESTADO_OFS), SINCRONIZADOR_ESTADO_NIVEL_B);
}

uint32_t sincronizador_forma_n(uintptr_t base)
{
    return SINCRONIZADOR_CAMPO(SINCRONIZADOR_REG(base, SINCRONIZADOR_FORMA_OFS), SINCRONIZADOR_FORMA_N);
}
