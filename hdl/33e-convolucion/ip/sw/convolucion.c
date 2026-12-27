/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "convolucion.h"

int convolucion_comprueba(uintptr_t base)
{
    return CONVOLUCION_REG(base, CONVOLUCION_ID_OFS) == CONVOLUCION_ID ? 0 : -1;
}

uint32_t convolucion_ancho_valor(uintptr_t base)
{
    return CONVOLUCION_CAMPO(CONVOLUCION_REG(base, CONVOLUCION_ANCHO_OFS), CONVOLUCION_ANCHO_VALOR);
}

uint32_t convolucion_fila0_k0(uintptr_t base)
{
    return CONVOLUCION_CAMPO(CONVOLUCION_REG(base, CONVOLUCION_FILA0_OFS), CONVOLUCION_FILA0_K0);
}

void convolucion_pon_fila0_k0(uintptr_t base, uint32_t v)
{
    uint32_t r = CONVOLUCION_REG(base, CONVOLUCION_FILA0_OFS);   /* un w1c a 1 se borraría */
    CONVOLUCION_REG(base, CONVOLUCION_FILA0_OFS) = (r & ~CONVOLUCION_FILA0_K0_MSK) | CONVOLUCION_PON(CONVOLUCION_FILA0_K0, v);
}

uint32_t convolucion_fila0_k1(uintptr_t base)
{
    return CONVOLUCION_CAMPO(CONVOLUCION_REG(base, CONVOLUCION_FILA0_OFS), CONVOLUCION_FILA0_K1);
}

void convolucion_pon_fila0_k1(uintptr_t base, uint32_t v)
{
    uint32_t r = CONVOLUCION_REG(base, CONVOLUCION_FILA0_OFS);   /* un w1c a 1 se borraría */
    CONVOLUCION_REG(base, CONVOLUCION_FILA0_OFS) = (r & ~CONVOLUCION_FILA0_K1_MSK) | CONVOLUCION_PON(CONVOLUCION_FILA0_K1, v);
}

uint32_t convolucion_fila0_k2(uintptr_t base)
{
    return CONVOLUCION_CAMPO(CONVOLUCION_REG(base, CONVOLUCION_FILA0_OFS), CONVOLUCION_FILA0_K2);
}

void convolucion_pon_fila0_k2(uintptr_t base, uint32_t v)
{
    uint32_t r = CONVOLUCION_REG(base, CONVOLUCION_FILA0_OFS);   /* un w1c a 1 se borraría */
    CONVOLUCION_REG(base, CONVOLUCION_FILA0_OFS) = (r & ~CONVOLUCION_FILA0_K2_MSK) | CONVOLUCION_PON(CONVOLUCION_FILA0_K2, v);
}

uint32_t convolucion_fila1_k3(uintptr_t base)
{
    return CONVOLUCION_CAMPO(CONVOLUCION_REG(base, CONVOLUCION_FILA1_OFS), CONVOLUCION_FILA1_K3);
}

void convolucion_pon_fila1_k3(uintptr_t base, uint32_t v)
{
    uint32_t r = CONVOLUCION_REG(base, CONVOLUCION_FILA1_OFS);   /* un w1c a 1 se borraría */
    CONVOLUCION_REG(base, CONVOLUCION_FILA1_OFS) = (r & ~CONVOLUCION_FILA1_K3_MSK) | CONVOLUCION_PON(CONVOLUCION_FILA1_K3, v);
}

uint32_t convolucion_fila1_k4(uintptr_t base)
{
    return CONVOLUCION_CAMPO(CONVOLUCION_REG(base, CONVOLUCION_FILA1_OFS), CONVOLUCION_FILA1_K4);
}

void convolucion_pon_fila1_k4(uintptr_t base, uint32_t v)
{
    uint32_t r = CONVOLUCION_REG(base, CONVOLUCION_FILA1_OFS);   /* un w1c a 1 se borraría */
    CONVOLUCION_REG(base, CONVOLUCION_FILA1_OFS) = (r & ~CONVOLUCION_FILA1_K4_MSK) | CONVOLUCION_PON(CONVOLUCION_FILA1_K4, v);
}

uint32_t convolucion_fila1_k5(uintptr_t base)
{
    return CONVOLUCION_CAMPO(CONVOLUCION_REG(base, CONVOLUCION_FILA1_OFS), CONVOLUCION_FILA1_K5);
}

void convolucion_pon_fila1_k5(uintptr_t base, uint32_t v)
{
    uint32_t r = CONVOLUCION_REG(base, CONVOLUCION_FILA1_OFS);   /* un w1c a 1 se borraría */
    CONVOLUCION_REG(base, CONVOLUCION_FILA1_OFS) = (r & ~CONVOLUCION_FILA1_K5_MSK) | CONVOLUCION_PON(CONVOLUCION_FILA1_K5, v);
}

uint32_t convolucion_fila2_k6(uintptr_t base)
{
    return CONVOLUCION_CAMPO(CONVOLUCION_REG(base, CONVOLUCION_FILA2_OFS), CONVOLUCION_FILA2_K6);
}

void convolucion_pon_fila2_k6(uintptr_t base, uint32_t v)
{
    uint32_t r = CONVOLUCION_REG(base, CONVOLUCION_FILA2_OFS);   /* un w1c a 1 se borraría */
    CONVOLUCION_REG(base, CONVOLUCION_FILA2_OFS) = (r & ~CONVOLUCION_FILA2_K6_MSK) | CONVOLUCION_PON(CONVOLUCION_FILA2_K6, v);
}

uint32_t convolucion_fila2_k7(uintptr_t base)
{
    return CONVOLUCION_CAMPO(CONVOLUCION_REG(base, CONVOLUCION_FILA2_OFS), CONVOLUCION_FILA2_K7);
}

void convolucion_pon_fila2_k7(uintptr_t base, uint32_t v)
{
    uint32_t r = CONVOLUCION_REG(base, CONVOLUCION_FILA2_OFS);   /* un w1c a 1 se borraría */
    CONVOLUCION_REG(base, CONVOLUCION_FILA2_OFS) = (r & ~CONVOLUCION_FILA2_K7_MSK) | CONVOLUCION_PON(CONVOLUCION_FILA2_K7, v);
}

uint32_t convolucion_fila2_k8(uintptr_t base)
{
    return CONVOLUCION_CAMPO(CONVOLUCION_REG(base, CONVOLUCION_FILA2_OFS), CONVOLUCION_FILA2_K8);
}

void convolucion_pon_fila2_k8(uintptr_t base, uint32_t v)
{
    uint32_t r = CONVOLUCION_REG(base, CONVOLUCION_FILA2_OFS);   /* un w1c a 1 se borraría */
    CONVOLUCION_REG(base, CONVOLUCION_FILA2_OFS) = (r & ~CONVOLUCION_FILA2_K8_MSK) | CONVOLUCION_PON(CONVOLUCION_FILA2_K8, v);
}

uint32_t convolucion_escala_desp(uintptr_t base)
{
    return CONVOLUCION_CAMPO(CONVOLUCION_REG(base, CONVOLUCION_ESCALA_OFS), CONVOLUCION_ESCALA_DESP);
}

void convolucion_pon_escala_desp(uintptr_t base, uint32_t v)
{
    uint32_t r = CONVOLUCION_REG(base, CONVOLUCION_ESCALA_OFS);   /* un w1c a 1 se borraría */
    CONVOLUCION_REG(base, CONVOLUCION_ESCALA_OFS) = (r & ~CONVOLUCION_ESCALA_DESP_MSK) | CONVOLUCION_PON(CONVOLUCION_ESCALA_DESP, v);
}

uint32_t convolucion_escala_sesgo(uintptr_t base)
{
    return CONVOLUCION_CAMPO(CONVOLUCION_REG(base, CONVOLUCION_ESCALA_OFS), CONVOLUCION_ESCALA_SESGO);
}

void convolucion_pon_escala_sesgo(uintptr_t base, uint32_t v)
{
    uint32_t r = CONVOLUCION_REG(base, CONVOLUCION_ESCALA_OFS);   /* un w1c a 1 se borraría */
    CONVOLUCION_REG(base, CONVOLUCION_ESCALA_OFS) = (r & ~CONVOLUCION_ESCALA_SESGO_MSK) | CONVOLUCION_PON(CONVOLUCION_ESCALA_SESGO, v);
}

uint32_t convolucion_estado_ocupacion(uintptr_t base)
{
    return CONVOLUCION_CAMPO(CONVOLUCION_REG(base, CONVOLUCION_ESTADO_OFS), CONVOLUCION_ESTADO_OCUPACION);
}
