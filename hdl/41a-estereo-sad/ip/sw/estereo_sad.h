/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 41a-estereo-sad: Estéreo por SAD de 3 × 3 y 16 disparidades. Igual en cualquier procesador: solo cambia la base. */
#ifndef ESTEREO_SAD_H
#define ESTEREO_SAD_H
#include <stdint.h>

#define ESTEREO_SAD_TAMANO 0x10u
#define ESTEREO_SAD_ID 0x41A00100u

/* ID: Identificador: 41A, versión 1.0 */
#define ESTEREO_SAD_ID_OFS 0x00u
#define ESTEREO_SAD_ID_RESET 0x41A00100u

/* GEOMETRIA: Píxeles por línea (15:0) y disparidades (31:16) */
#define ESTEREO_SAD_GEOMETRIA_OFS 0x04u
#define ESTEREO_SAD_GEOMETRIA_RESET 0x001000A0u

/* ESTADO: Estado del flujo de salida */
#define ESTEREO_SAD_ESTADO_OFS 0x08u
#define ESTEREO_SAD_ESTADO_OCUPACION_POS 0u
#define ESTEREO_SAD_ESTADO_OCUPACION_MSK 0x0000003Fu
#define ESTEREO_SAD_ESTADO_DESB_POS 8u
#define ESTEREO_SAD_ESTADO_DESB_MSK 0x00000100u

/* acceso: base es la dirección del periférico para el procesador */
#define ESTEREO_SAD_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define ESTEREO_SAD_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define ESTEREO_SAD_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un estereo_sad de esta versión; -1 si no */
int estereo_sad_comprueba(uintptr_t base);
uint32_t estereo_sad_geometria_valor(uintptr_t base);
uint32_t estereo_sad_estado_ocupacion(uintptr_t base);
uint32_t estereo_sad_estado_desb(uintptr_t base);
void estereo_sad_borra_estado_desb(uintptr_t base);

#endif
