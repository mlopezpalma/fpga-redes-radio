/* S1: cámara, mediana, Sobel y centroide. Pone el umbral, recoge por el DMA los resultados de 8 imágenes (una
 * palabra de 128 bits cada una) y calcula el centroide de los bordes de cada una. Drivers generados de 33c, 33b,
 * 33a y 33d; las bases, de direcciones.h (evidencia de Vivado). El OV7670 se configura antes por SCCB (no aquí). */
#include <stdint.h>
#include "direcciones.h"
#include "dma.h"
#include "captura_dvp.h"
#include "mediana.h"
#include "sobel.h"
#include "centroide.h"

#define IMAGENES 8
static uint32_t res[IMAGENES][4] __attribute__((aligned(64)));
static uint32_t cx[IMAGENES], cy[IMAGENES];

/* bits sueltos de la palabra de resultados: N, Σx, Σy, xmin, xmax, ymin, ymax, uno tras otro desde el bit 0 */
static uint64_t campo(const uint32_t *w, unsigned pos, unsigned ancho)
{
    uint64_t v = 0;
    unsigned k;
    for (k = 0; k < ancho; k++)
        v |= (uint64_t)((w[(pos + k) / 32] >> ((pos + k) % 32)) & 1u) << k;
    return v;
}

static unsigned bits(uint64_t v) { unsigned b = 0; while ((1ull << b) < v) b++; return b; }

int main(void)
{
    uint32_t k;
    uint64_t an, al, n, sx, sy;
    unsigned bn, bsx;
    if (captura_dvp_comprueba(BASE_CAM) || mediana_comprueba(BASE_MED) || sobel_comprueba(BASE_SOB) ||
        centroide_comprueba(BASE_CEN))
        return 1;
    an = centroide_tamano_ancho(BASE_CEN);
    al = centroide_tamano_alto(BASE_CEN);
    if (sobel_ancho_valor(BASE_SOB) != an || mediana_ancho_valor(BASE_MED) != an)
        return 2;                                 /* las tres IP deben esperar el mismo ancho de línea */
    bn = bits(an * al + 1);                       /* los anchos de los campos, como en 33d */
    bsx = bits(an * al * (an - 1) + 1);
    centroide_pon_umbral_valor(BASE_CEN, 128);
    for (k = 0; k < IMAGENES; k++) {              /* una transferencia por imagen: tlast en cada palabra */
        dma_recibe(BASE_DMA, res[k], sizeof res[k]);
        while (!dma_s2mm_acabado(BASE_DMA))
            ;
    }
    for (k = 0; k < IMAGENES; k++) {
        n = campo(res[k], 0, bn);
        sx = campo(res[k], bn, bsx);
        sy = campo(res[k], bn + bsx, bits(an * al * (al - 1) + 1));
        cx[k] = n ? (uint32_t)(sx / n) : 0;
        cy[k] = n ? (uint32_t)(sy / n) : 0;
    }
    if (centroide_estado_desb(BASE_CEN))
        return 3;
    return 0;
}
