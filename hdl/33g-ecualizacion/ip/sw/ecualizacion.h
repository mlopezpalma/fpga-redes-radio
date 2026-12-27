/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 33g-ecualizacion: Ecualización de histograma y tabla gamma. Igual en cualquier procesador: solo cambia la base. */
#ifndef ECUALIZACION_H
#define ECUALIZACION_H
#include <stdint.h>

#define ECUALIZACION_TAMANO 0x20u
#define ECUALIZACION_ID 0x33100100u

/* ID: Identificador: 33G, versión 1.0 */
#define ECUALIZACION_ID_OFS 0x00u
#define ECUALIZACION_ID_RESET 0x33100100u

/* CTRL: Control */
#define ECUALIZACION_CTRL_OFS 0x04u
#define ECUALIZACION_CTRL_MODO_POS 0u
#define ECUALIZACION_CTRL_MODO_MSK 0x00000001u
#define ECUALIZACION_CTRL_IRQ_EN_POS 1u
#define ECUALIZACION_CTRL_IRQ_EN_MSK 0x00000002u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define ECUALIZACION_ESTADO_OFS 0x08u
#define ECUALIZACION_ESTADO_IMAGEN_POS 0u
#define ECUALIZACION_ESTADO_IMAGEN_MSK 0x00000001u
#define ECUALIZACION_ESTADO_LISTO_POS 1u
#define ECUALIZACION_ESTADO_LISTO_MSK 0x00000002u
#define ECUALIZACION_ESTADO_OCUPACION_POS 2u
#define ECUALIZACION_ESTADO_OCUPACION_MSK 0x0000007Cu

/* TABLA: Escritura de una casilla de la tabla activa (solo en modo 1) */
#define ECUALIZACION_TABLA_OFS 0x0Cu
#define ECUALIZACION_TABLA_DIR_POS 0u
#define ECUALIZACION_TABLA_DIR_MSK 0x000000FFu
#define ECUALIZACION_TABLA_DATO_POS 8u
#define ECUALIZACION_TABLA_DATO_MSK 0x0000FF00u
#define ECUALIZACION_TABLA_ESC_POS 16u
#define ECUALIZACION_TABLA_ESC_MSK 0x00010000u

/* TAMANO: Tamaño de la imagen */
#define ECUALIZACION_TAMANO_OFS 0x10u
#define ECUALIZACION_TAMANO_RESET 0x01E00280u
#define ECUALIZACION_TAMANO_ANCHO_POS 0u
#define ECUALIZACION_TAMANO_ANCHO_MSK 0x00000FFFu
#define ECUALIZACION_TAMANO_ALTO_POS 16u
#define ECUALIZACION_TAMANO_ALTO_MSK 0x0FFF0000u

/* acceso: base es la dirección del periférico para el procesador */
#define ECUALIZACION_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define ECUALIZACION_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define ECUALIZACION_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un ecualizacion de esta versión; -1 si no */
int ecualizacion_comprueba(uintptr_t base);
uint32_t ecualizacion_ctrl_modo(uintptr_t base);
void ecualizacion_pon_ctrl_modo(uintptr_t base, uint32_t v);
uint32_t ecualizacion_ctrl_irq_en(uintptr_t base);
void ecualizacion_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t ecualizacion_estado_imagen(uintptr_t base);
void ecualizacion_borra_estado_imagen(uintptr_t base);
uint32_t ecualizacion_estado_listo(uintptr_t base);
uint32_t ecualizacion_estado_ocupacion(uintptr_t base);
uint32_t ecualizacion_tabla_dir(uintptr_t base);
void ecualizacion_pon_tabla_dir(uintptr_t base, uint32_t v);
uint32_t ecualizacion_tabla_dato(uintptr_t base);
void ecualizacion_pon_tabla_dato(uintptr_t base, uint32_t v);
void ecualizacion_dispara_tabla_esc(uintptr_t base);
uint32_t ecualizacion_tamano_ancho(uintptr_t base);
uint32_t ecualizacion_tamano_alto(uintptr_t base);

#endif
