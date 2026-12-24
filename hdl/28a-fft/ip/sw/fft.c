/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "fft.h"

int fft_comprueba(uintptr_t base)
{
    return FFT_REG(base, FFT_ID_OFS) == FFT_ID ? 0 : -1;
}

uint32_t fft_puntos_valor(uintptr_t base)
{
    return FFT_CAMPO(FFT_REG(base, FFT_PUNTOS_OFS), FFT_PUNTOS_VALOR);
}

uint32_t fft_estado_ocupacion(uintptr_t base)
{
    return FFT_CAMPO(FFT_REG(base, FFT_ESTADO_OFS), FFT_ESTADO_OCUPACION);
}
