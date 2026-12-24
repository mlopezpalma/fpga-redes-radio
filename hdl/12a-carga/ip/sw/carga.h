/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 12a-carga: Carga de prueba con firma. Igual en cualquier procesador: solo cambia la base. */
#ifndef CARGA_H
#define CARGA_H
#include <stdint.h>

#define CARGA_TAMANO 0x10u
#define CARGA_ID 0x12A00100u

/* ID: Identificador: 12A, versión 1.0 */
#define CARGA_ID_OFS 0x00u
#define CARGA_ID_RESET 0x12A00100u

/* CTRL: Control */
#define CARGA_CTRL_OFS 0x04u
#define CARGA_CTRL_EN_POS 0u
#define CARGA_CTRL_EN_MSK 0x00000001u
#define CARGA_CTRL_IRQ_EN_POS 1u
#define CARGA_CTRL_IRQ_EN_MSK 0x00000002u

/* ESTADO: Estado */
#define CARGA_ESTADO_OFS 0x08u
#define CARGA_ESTADO_FIN_POS 0u
#define CARGA_ESTADO_FIN_MSK 0x00000001u
#define CARGA_ESTADO_PARADA_POS 1u
#define CARGA_ESTADO_PARADA_MSK 0x00000002u

/* FIRMA: Salida de la cadena XOR (la firma final al parar) */
#define CARGA_FIRMA_OFS 0x0Cu
#define CARGA_FIRMA_VALOR_POS 0u
#define CARGA_FIRMA_VALOR_MSK 0x0000FFFFu

/* acceso: base es la dirección del periférico para el procesador */
#define CARGA_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define CARGA_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define CARGA_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un carga de esta versión; -1 si no */
int carga_comprueba(uintptr_t base);
uint32_t carga_ctrl_en(uintptr_t base);
void carga_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t carga_ctrl_irq_en(uintptr_t base);
void carga_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t carga_estado_fin(uintptr_t base);
void carga_borra_estado_fin(uintptr_t base);
uint32_t carga_estado_parada(uintptr_t base);
uint32_t carga_firma_valor(uintptr_t base);

#endif
