/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 60a-cfar: Detector de ocupación CA-CFAR. Igual en cualquier procesador: solo cambia la base. */
#ifndef CFAR_H
#define CFAR_H
#include <stdint.h>

#define CFAR_TAMANO 0x10u
#define CFAR_ID 0x60A00100u

/* ID: Identificador: 60A, versión 1.0 */
#define CFAR_ID_OFS 0x00u
#define CFAR_ID_RESET 0x60A00100u

/* FORMA: Parámetros del detector */
#define CFAR_FORMA_OFS 0x04u
#define CFAR_FORMA_RESET 0x000F8057u
#define CFAR_FORMA_TQ_POS 0u
#define CFAR_FORMA_TQ_MSK 0x00000FFFu
#define CFAR_FORMA_FT_POS 12u
#define CFAR_FORMA_FT_MSK 0x0000F000u
#define CFAR_FORMA_C_POS 16u
#define CFAR_FORMA_C_MSK 0x00FF0000u

/* CTRL: Control */
#define CFAR_CTRL_OFS 0x08u
#define CFAR_CTRL_IRQ_EN_POS 0u
#define CFAR_CTRL_IRQ_EN_MSK 0x00000001u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define CFAR_ESTADO_OFS 0x0Cu
#define CFAR_ESTADO_MASCARA_POS 0u
#define CFAR_ESTADO_MASCARA_MSK 0x00000001u
#define CFAR_ESTADO_DESB_DET_POS 1u
#define CFAR_ESTADO_DESB_DET_MSK 0x00000002u
#define CFAR_ESTADO_DESB_OCU_POS 2u
#define CFAR_ESTADO_DESB_OCU_MSK 0x00000004u
#define CFAR_ESTADO_OCUPADO_POS 3u
#define CFAR_ESTADO_OCUPADO_MSK 0x00000008u

/* acceso: base es la dirección del periférico para el procesador */
#define CFAR_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define CFAR_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define CFAR_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un cfar de esta versión; -1 si no */
int cfar_comprueba(uintptr_t base);
uint32_t cfar_forma_tq(uintptr_t base);
uint32_t cfar_forma_ft(uintptr_t base);
uint32_t cfar_forma_c(uintptr_t base);
uint32_t cfar_ctrl_irq_en(uintptr_t base);
void cfar_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t cfar_estado_mascara(uintptr_t base);
void cfar_borra_estado_mascara(uintptr_t base);
uint32_t cfar_estado_desb_det(uintptr_t base);
void cfar_borra_estado_desb_det(uintptr_t base);
uint32_t cfar_estado_desb_ocu(uintptr_t base);
void cfar_borra_estado_desb_ocu(uintptr_t base);
uint32_t cfar_estado_ocupado(uintptr_t base);

#endif
