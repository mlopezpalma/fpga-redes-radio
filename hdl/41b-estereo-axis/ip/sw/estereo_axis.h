/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 41b-estereo-axis: Acelerador estéreo con AXI. Igual en cualquier procesador: solo cambia la base. */
#ifndef ESTEREO_AXIS_H
#define ESTEREO_AXIS_H
#include <stdint.h>

#define ESTEREO_AXIS_TAMANO 0x20u
#define ESTEREO_AXIS_ID 0x36B00100u

/* ID: Identificador del núcleo (36B, versión 1.0: número anterior a la renumeración) */
#define ESTEREO_AXIS_ID_OFS 0x00u
#define ESTEREO_AXIS_ID_RESET 0x36B00100u

/* CTRL: Control */
#define ESTEREO_AXIS_CTRL_OFS 0x04u
#define ESTEREO_AXIS_CTRL_REINICIO_POS 0u
#define ESTEREO_AXIS_CTRL_REINICIO_MSK 0x00000001u

/* IMAGENES: Imágenes completas que han salido */
#define ESTEREO_AXIS_IMAGENES_OFS 0x08u

/* PARADAS: Ciclos con la salida válida y el destino parado */
#define ESTEREO_AXIS_PARADAS_OFS 0x0Cu

/* ESPERAS: Ciclos esperando a la fuente con la entrada lista */
#define ESTEREO_AXIS_ESPERAS_OFS 0x10u

/* GEOMETRIA: ANCHO (15:0) y ALTO (31:16) */
#define ESTEREO_AXIS_GEOMETRIA_OFS 0x14u
#define ESTEREO_AXIS_GEOMETRIA_RESET 0x007800A0u

/* DISPARIDADES: Disparidades (D) */
#define ESTEREO_AXIS_DISPARIDADES_OFS 0x18u
#define ESTEREO_AXIS_DISPARIDADES_RESET 0x00000010u

/* acceso: base es la dirección del periférico para el procesador */
#define ESTEREO_AXIS_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define ESTEREO_AXIS_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define ESTEREO_AXIS_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un estereo_axis de esta versión; -1 si no */
int estereo_axis_comprueba(uintptr_t base);
void estereo_axis_dispara_ctrl_reinicio(uintptr_t base);
uint32_t estereo_axis_imagenes_valor(uintptr_t base);
uint32_t estereo_axis_paradas_valor(uintptr_t base);
uint32_t estereo_axis_esperas_valor(uintptr_t base);
uint32_t estereo_axis_geometria_valor(uintptr_t base);
uint32_t estereo_axis_disparidades_valor(uintptr_t base);

#endif
