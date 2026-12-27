/* S6: ecualizar, suavizar, abrir y medir. Programa el gaussiano 1-2-1 en 33e, la apertura en las dos 33f (umbral y
 * erosión, y dilatación) y el umbral de 33d; deja que 33g ecualice cada imagen con la tabla de la anterior; recoge
 * por el DMA los resultados de 8 imágenes (una palabra de 128 bits cada una) y calcula el área, el centro y la caja
 * del objeto. Drivers generados de 33c, 33g, 33e, 33f y 33d; las bases, de direcciones.h (evidencia de Vivado). */
#include <stdint.h>
#include "direcciones.h"
#include "dma.h"
#include "captura_dvp.h"
#include "ecualizacion.h"
#include "convolucion.h"
#include "morfologia.h"
#include "centroide.h"

#define IMAGENES 8
#define UMBRAL 200                /* sobre la imagen ecualizada y suavizada */
static uint32_t res[IMAGENES][4] __attribute__((aligned(64)));
static uint32_t area[IMAGENES], cx[IMAGENES], cy[IMAGENES];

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

static void gauss(uintptr_t b)    /* (1, 2, 1)ᵀ(1, 2, 1) / 16 */
{
    convolucion_pon_fila0_k0(b, 1); convolucion_pon_fila0_k1(b, 2); convolucion_pon_fila0_k2(b, 1);
    convolucion_pon_fila1_k3(b, 2); convolucion_pon_fila1_k4(b, 4); convolucion_pon_fila1_k5(b, 2);
    convolucion_pon_fila2_k6(b, 1); convolucion_pon_fila2_k7(b, 2); convolucion_pon_fila2_k8(b, 1);
    convolucion_pon_escala_desp(b, 4);
    convolucion_pon_escala_sesgo(b, 0);
}

int main(void)
{
    uint32_t k;
    uint64_t an, al, n, sx, sy;
    unsigned bn, bsx;
    if (captura_dvp_comprueba(BASE_CAM) || ecualizacion_comprueba(BASE_ECU) || convolucion_comprueba(BASE_GAU) ||
        morfologia_comprueba(BASE_ERO) || morfologia_comprueba(BASE_DIL) || centroide_comprueba(BASE_CEN))
        return 1;
    an = centroide_tamano_ancho(BASE_CEN);
    al = centroide_tamano_alto(BASE_CEN);
    if (ecualizacion_tamano_ancho(BASE_ECU) != an || ecualizacion_tamano_alto(BASE_ECU) != al ||
        convolucion_ancho_valor(BASE_GAU) != an || morfologia_ancho_valor(BASE_ERO) != an ||
        morfologia_ancho_valor(BASE_DIL) != an)
        return 2;                                 /* todas deben esperar la misma imagen */
    bn = bits(an * al + 1);                       /* los anchos de los campos, como en 33d */
    bsx = bits(an * al * (an - 1) + 1);
    ecualizacion_pon_ctrl_modo(BASE_ECU, 0);      /* cada imagen, con la tabla de la anterior */
    gauss(BASE_GAU);
    morfologia_pon_umbral_valor(BASE_ERO, UMBRAL);
    morfologia_pon_ctrl_modo(BASE_ERO, 1);        /* erosión */
    morfologia_pon_umbral_valor(BASE_DIL, 127);   /* ya es 0 o 255 */
    morfologia_pon_ctrl_modo(BASE_DIL, 2);        /* dilatación: con la anterior, la apertura */
    centroide_pon_umbral_valor(BASE_CEN, 127);
    for (k = 0; k < IMAGENES; k++) {              /* una transferencia por imagen: tlast en cada palabra */
        dma_recibe(BASE_DMA, res[k], sizeof res[k]);
        while (!dma_s2mm_acabado(BASE_DMA))
            ;
    }
    for (k = 0; k < IMAGENES; k++) {
        n = campo(res[k], 0, bn);
        sx = campo(res[k], bn, bsx);
        sy = campo(res[k], bn + bsx, bits(an * al * (al - 1) + 1));
        area[k] = (uint32_t)n;
        cx[k] = n ? (uint32_t)(sx / n) : 0;
        cy[k] = n ? (uint32_t)(sy / n) : 0;
    }
    if (centroide_estado_desb(BASE_CEN))
        return 3;
    return 0;
}
