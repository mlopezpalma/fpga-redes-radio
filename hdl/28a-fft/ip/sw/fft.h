/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 28a-fft: FFT radix-2 en flujo de 256 puntos. Igual en cualquier procesador: solo cambia la base. */
#ifndef FFT_H
#define FFT_H
#include <stdint.h>

#define FFT_TAMANO 0x10u
#define FFT_ID 0x28A00100u

/* ID: Identificador: 28A, versión 1.0 */
#define FFT_ID_OFS 0x00u
#define FFT_ID_RESET 0x28A00100u

/* PUNTOS: Puntos de la transformada (N) */
#define FFT_PUNTOS_OFS 0x04u
#define FFT_PUNTOS_RESET 0x00000100u
#define FFT_PUNTOS_VALOR_POS 0u
#define FFT_PUNTOS_VALOR_MSK 0x0000FFFFu

/* ESTADO: Estado del flujo de salida */
#define FFT_ESTADO_OFS 0x08u
#define FFT_ESTADO_OCUPACION_POS 0u
#define FFT_ESTADO_OCUPACION_MSK 0x000007FFu

/* acceso: base es la dirección del periférico para el procesador */
#define FFT_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define FFT_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define FFT_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un fft de esta versión; -1 si no */
int fft_comprueba(uintptr_t base);
uint32_t fft_puntos_valor(uintptr_t base);
uint32_t fft_estado_ocupacion(uintptr_t base);

#endif
