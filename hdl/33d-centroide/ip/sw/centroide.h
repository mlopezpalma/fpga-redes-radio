/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 33d-centroide: Umbral, momentos y caja de un objeto. Igual en cualquier procesador: solo cambia la base. */
#ifndef CENTROIDE_H
#define CENTROIDE_H
#include <stdint.h>

#define CENTROIDE_TAMANO 0x20u
#define CENTROIDE_ID 0x33D00100u

/* ID: Identificador: 33D, versión 1.0 */
#define CENTROIDE_ID_OFS 0x00u
#define CENTROIDE_ID_RESET 0x33D00100u

/* CTRL: Control */
#define CENTROIDE_CTRL_OFS 0x04u
#define CENTROIDE_CTRL_IRQ_EN_POS 0u
#define CENTROIDE_CTRL_IRQ_EN_MSK 0x00000001u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define CENTROIDE_ESTADO_OFS 0x08u
#define CENTROIDE_ESTADO_IMAGEN_POS 0u
#define CENTROIDE_ESTADO_IMAGEN_MSK 0x00000001u
#define CENTROIDE_ESTADO_DESB_POS 1u
#define CENTROIDE_ESTADO_DESB_MSK 0x00000002u

/* UMBRAL: Un píxel cuenta si es mayor que UMBRAL */
#define CENTROIDE_UMBRAL_OFS 0x0Cu
#define CENTROIDE_UMBRAL_RESET 0x00000080u
#define CENTROIDE_UMBRAL_VALOR_POS 0u
#define CENTROIDE_UMBRAL_VALOR_MSK 0x000000FFu

/* TAMANO: Tamaño de la imagen */
#define CENTROIDE_TAMANO_OFS 0x10u
#define CENTROIDE_TAMANO_RESET 0x01E00280u
#define CENTROIDE_TAMANO_ANCHO_POS 0u
#define CENTROIDE_TAMANO_ANCHO_MSK 0x00000FFFu
#define CENTROIDE_TAMANO_ALTO_POS 16u
#define CENTROIDE_TAMANO_ALTO_MSK 0x0FFF0000u

/* acceso: base es la dirección del periférico para el procesador */
#define CENTROIDE_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define CENTROIDE_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define CENTROIDE_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un centroide de esta versión; -1 si no */
int centroide_comprueba(uintptr_t base);
uint32_t centroide_ctrl_irq_en(uintptr_t base);
void centroide_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t centroide_estado_imagen(uintptr_t base);
void centroide_borra_estado_imagen(uintptr_t base);
uint32_t centroide_estado_desb(uintptr_t base);
void centroide_borra_estado_desb(uintptr_t base);
uint32_t centroide_umbral_valor(uintptr_t base);
void centroide_pon_umbral_valor(uintptr_t base, uint32_t v);
uint32_t centroide_tamano_ancho(uintptr_t base);
uint32_t centroide_tamano_alto(uintptr_t base);

#endif
