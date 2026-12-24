/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 31c-clasificador: Clasificador de sonidos. Igual en cualquier procesador: solo cambia la base. */
#ifndef CLASIFICADOR_H
#define CLASIFICADOR_H
#include <stdint.h>

#define CLASIFICADOR_TAMANO 0x20u
#define CLASIFICADOR_ID 0x31C00100u

/* ID: Identificador: 31C, versión 1.0 */
#define CLASIFICADOR_ID_OFS 0x00u
#define CLASIFICADOR_ID_RESET 0x31C00100u

/* CTRL: Control */
#define CLASIFICADOR_CTRL_OFS 0x04u
#define CLASIFICADOR_CTRL_IRQ_EN_POS 0u
#define CLASIFICADOR_CTRL_IRQ_EN_MSK 0x00000001u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define CLASIFICADOR_ESTADO_OFS 0x08u
#define CLASIFICADOR_ESTADO_TRAMA_POS 0u
#define CLASIFICADOR_ESTADO_TRAMA_MSK 0x00000001u
#define CLASIFICADOR_ESTADO_DESB_POS 1u
#define CLASIFICADOR_ESTADO_DESB_MSK 0x00000002u

/* CLASE: Última clase: 0 silencio, 1 tono, 2 ruido, 3 golpe */
#define CLASIFICADOR_CLASE_OFS 0x0Cu
#define CLASIFICADOR_CLASE_VALOR_POS 0u
#define CLASIFICADOR_CLASE_VALOR_MSK 0x00000003u

/* PUNT: Logit de la última clase (24 bits con signo) */
#define CLASIFICADOR_PUNT_OFS 0x10u
#define CLASIFICADOR_PUNT_VALOR_POS 0u
#define CLASIFICADOR_PUNT_VALOR_MSK 0x00FFFFFFu

/* RASGOS: Rasgos de la última trama */
#define CLASIFICADOR_RASGOS_OFS 0x14u
#define CLASIFICADOR_RASGOS_F0_POS 0u
#define CLASIFICADOR_RASGOS_F0_MSK 0x000003FFu
#define CLASIFICADOR_RASGOS_F1_POS 10u
#define CLASIFICADOR_RASGOS_F1_MSK 0x000FFC00u
#define CLASIFICADOR_RASGOS_F2_POS 20u
#define CLASIFICADOR_RASGOS_F2_MSK 0x3FF00000u

/* RASGO3: L(M) + 8·LN − L(A): factor de cresta */
#define CLASIFICADOR_RASGO3_OFS 0x18u
#define CLASIFICADOR_RASGO3_VALOR_POS 0u
#define CLASIFICADOR_RASGO3_VALOR_MSK 0x000003FFu

/* MUESTRAS: Muestras por trama (2^LN) */
#define CLASIFICADOR_MUESTRAS_OFS 0x1Cu
#define CLASIFICADOR_MUESTRAS_RESET 0x00000200u
#define CLASIFICADOR_MUESTRAS_VALOR_POS 0u
#define CLASIFICADOR_MUESTRAS_VALOR_MSK 0x0000FFFFu

/* acceso: base es la dirección del periférico para el procesador */
#define CLASIFICADOR_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define CLASIFICADOR_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define CLASIFICADOR_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un clasificador de esta versión; -1 si no */
int clasificador_comprueba(uintptr_t base);
uint32_t clasificador_ctrl_irq_en(uintptr_t base);
void clasificador_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t clasificador_estado_trama(uintptr_t base);
void clasificador_borra_estado_trama(uintptr_t base);
uint32_t clasificador_estado_desb(uintptr_t base);
void clasificador_borra_estado_desb(uintptr_t base);
uint32_t clasificador_clase_valor(uintptr_t base);
uint32_t clasificador_punt_valor(uintptr_t base);
uint32_t clasificador_rasgos_f0(uintptr_t base);
uint32_t clasificador_rasgos_f1(uintptr_t base);
uint32_t clasificador_rasgos_f2(uintptr_t base);
uint32_t clasificador_rasgo3_valor(uintptr_t base);
uint32_t clasificador_muestras_valor(uintptr_t base);

#endif
