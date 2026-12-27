/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "ecualizacion.h"

int ecualizacion_comprueba(uintptr_t base)
{
    return ECUALIZACION_REG(base, ECUALIZACION_ID_OFS) == ECUALIZACION_ID ? 0 : -1;
}

uint32_t ecualizacion_ctrl_modo(uintptr_t base)
{
    return ECUALIZACION_CAMPO(ECUALIZACION_REG(base, ECUALIZACION_CTRL_OFS), ECUALIZACION_CTRL_MODO);
}

void ecualizacion_pon_ctrl_modo(uintptr_t base, uint32_t v)
{
    uint32_t r = ECUALIZACION_REG(base, ECUALIZACION_CTRL_OFS);   /* un w1c a 1 se borraría */
    ECUALIZACION_REG(base, ECUALIZACION_CTRL_OFS) = (r & ~ECUALIZACION_CTRL_MODO_MSK) | ECUALIZACION_PON(ECUALIZACION_CTRL_MODO, v);
}

uint32_t ecualizacion_ctrl_irq_en(uintptr_t base)
{
    return ECUALIZACION_CAMPO(ECUALIZACION_REG(base, ECUALIZACION_CTRL_OFS), ECUALIZACION_CTRL_IRQ_EN);
}

void ecualizacion_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = ECUALIZACION_REG(base, ECUALIZACION_CTRL_OFS);   /* un w1c a 1 se borraría */
    ECUALIZACION_REG(base, ECUALIZACION_CTRL_OFS) = (r & ~ECUALIZACION_CTRL_IRQ_EN_MSK) | ECUALIZACION_PON(ECUALIZACION_CTRL_IRQ_EN, v);
}

uint32_t ecualizacion_estado_imagen(uintptr_t base)
{
    return ECUALIZACION_CAMPO(ECUALIZACION_REG(base, ECUALIZACION_ESTADO_OFS), ECUALIZACION_ESTADO_IMAGEN);
}

void ecualizacion_borra_estado_imagen(uintptr_t base)
{
    ECUALIZACION_REG(base, ECUALIZACION_ESTADO_OFS) = ECUALIZACION_ESTADO_IMAGEN_MSK;
}

uint32_t ecualizacion_estado_listo(uintptr_t base)
{
    return ECUALIZACION_CAMPO(ECUALIZACION_REG(base, ECUALIZACION_ESTADO_OFS), ECUALIZACION_ESTADO_LISTO);
}

uint32_t ecualizacion_estado_ocupacion(uintptr_t base)
{
    return ECUALIZACION_CAMPO(ECUALIZACION_REG(base, ECUALIZACION_ESTADO_OFS), ECUALIZACION_ESTADO_OCUPACION);
}

uint32_t ecualizacion_tabla_dir(uintptr_t base)
{
    return ECUALIZACION_CAMPO(ECUALIZACION_REG(base, ECUALIZACION_TABLA_OFS), ECUALIZACION_TABLA_DIR);
}

void ecualizacion_pon_tabla_dir(uintptr_t base, uint32_t v)
{
    uint32_t r = ECUALIZACION_REG(base, ECUALIZACION_TABLA_OFS);   /* un w1c a 1 se borraría */
    ECUALIZACION_REG(base, ECUALIZACION_TABLA_OFS) = (r & ~ECUALIZACION_TABLA_DIR_MSK) | ECUALIZACION_PON(ECUALIZACION_TABLA_DIR, v);
}

uint32_t ecualizacion_tabla_dato(uintptr_t base)
{
    return ECUALIZACION_CAMPO(ECUALIZACION_REG(base, ECUALIZACION_TABLA_OFS), ECUALIZACION_TABLA_DATO);
}

void ecualizacion_pon_tabla_dato(uintptr_t base, uint32_t v)
{
    uint32_t r = ECUALIZACION_REG(base, ECUALIZACION_TABLA_OFS);   /* un w1c a 1 se borraría */
    ECUALIZACION_REG(base, ECUALIZACION_TABLA_OFS) = (r & ~ECUALIZACION_TABLA_DATO_MSK) | ECUALIZACION_PON(ECUALIZACION_TABLA_DATO, v);
}

void ecualizacion_dispara_tabla_esc(uintptr_t base)
{
    ECUALIZACION_REG(base, ECUALIZACION_TABLA_OFS) = ECUALIZACION_TABLA_ESC_MSK;
}

uint32_t ecualizacion_tamano_ancho(uintptr_t base)
{
    return ECUALIZACION_CAMPO(ECUALIZACION_REG(base, ECUALIZACION_TAMANO_OFS), ECUALIZACION_TAMANO_ANCHO);
}

uint32_t ecualizacion_tamano_alto(uintptr_t base)
{
    return ECUALIZACION_CAMPO(ECUALIZACION_REG(base, ECUALIZACION_TAMANO_OFS), ECUALIZACION_TAMANO_ALTO);
}
