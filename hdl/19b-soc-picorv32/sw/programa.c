/* 19b: la neurona de producto escalar en software y con el acelerador 19a. */
#include <stdint.h>

#define ACEL   ((volatile uint32_t *)0x10000000)   /* registros de 19a */
#define SALIDA (*(volatile uint32_t *)0x20000000)  /* puerto de salida */
#define X      ((const int8_t *)0x800)             /* entradas, del banco */
#define W      ((const int8_t *)0xC00)             /* pesos, del banco */

static inline uint32_t ciclos(void)
{
    uint32_t c;
    __asm__ volatile ("rdcycle %0" : "=r"(c));
    return c;
}

static inline uint32_t instrucciones(void)
{
    uint32_t c;
    __asm__ volatile ("rdinstret %0" : "=r"(c));
    return c;
}

__attribute__((noinline))
int32_t producto_sw(const int8_t *x, const int8_t *w, int n)
{
    int32_t s = 0;
    for (int i = 0; i < n; i++)
        s += x[i] * w[i];
    return s;
}

__attribute__((noinline))
int32_t producto_hw(const int8_t *x, const int8_t *w, int n)
{
    const uint32_t *px = (const uint32_t *)x, *pw = (const uint32_t *)w;
    ACEL[1] = 1;                        /* borra ACC y N */
    for (int i = 0; i < n / 4; i++) {
        ACEL[2] = px[i];                /* cuatro entradas */
        ACEL[3] = pw[i];                /* cuatro pesos: suma 4 productos */
    }
    return (int32_t)ACEL[4];
}

/* Mide una función: escribe el resultado, los ciclos y las instrucciones. */
static void mide(int32_t (*f)(const int8_t *, const int8_t *, int), int n)
{
    uint32_t c0 = ciclos(), i0 = instrucciones();
    int32_t s = f(X, W, n);
    uint32_t c1 = ciclos(), i1 = instrucciones();
    SALIDA = (uint32_t)s;
    SALIDA = c1 - c0;
    SALIDA = i1 - i0;
}

int main(void)
{
    static const int tallas[] = {4, 8, 16, 32, 64, 128, 256};
    for (int k = 0; k < 7; k++) {
        mide(producto_sw, tallas[k]);
        mide(producto_hw, tallas[k]);
        ACEL[6] = 8;                    /* DESPL: escala de la ReLU */
        SALIDA = ACEL[7];               /* RES, la salida int8 de la neurona */
    }
    SALIDA = 0x19B0FFFF;                /* fin */
    return 0;
}
