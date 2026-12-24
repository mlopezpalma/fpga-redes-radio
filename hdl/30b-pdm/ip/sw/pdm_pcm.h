/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 30b-pdm: Micrófono PDM a PCM. Igual en cualquier procesador: solo cambia la base. */
#ifndef PDM_PCM_H
#define PDM_PCM_H
#include <stdint.h>

#define PDM_PCM_TAMANO 0x10u
#define PDM_PCM_ID 0x30B00100u

/* ID: Identificador: 30B, versión 1.0 */
#define PDM_PCM_ID_OFS 0x00u
#define PDM_PCM_ID_RESET 0x30B00100u

/* CTRL: Control */
#define PDM_PCM_CTRL_OFS 0x04u
#define PDM_PCM_CTRL_EN_POS 0u
#define PDM_PCM_CTRL_EN_MSK 0x00000001u
#define PDM_PCM_CTRL_IRQ_EN_POS 1u
#define PDM_PCM_CTRL_IRQ_EN_MSK 0x00000002u

/* ESTADO: Estado; escribir 1 borra */
#define PDM_PCM_ESTADO_OFS 0x08u
#define PDM_PCM_ESTADO_DESB_POS 0u
#define PDM_PCM_ESTADO_DESB_MSK 0x00000001u
#define PDM_PCM_ESTADO_OCUPACION_POS 8u
#define PDM_PCM_ESTADO_OCUPACION_MSK 0x00001F00u

/* DIEZMADO: Diezmado R del CIC */
#define PDM_PCM_DIEZMADO_OFS 0x0Cu
#define PDM_PCM_DIEZMADO_RESET 0x00000040u
#define PDM_PCM_DIEZMADO_VALOR_POS 0u
#define PDM_PCM_DIEZMADO_VALOR_MSK 0x000000FFu

/* acceso: base es la dirección del periférico para el procesador */
#define PDM_PCM_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define PDM_PCM_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define PDM_PCM_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un pdm_pcm de esta versión; -1 si no */
int pdm_pcm_comprueba(uintptr_t base);
uint32_t pdm_pcm_ctrl_en(uintptr_t base);
void pdm_pcm_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t pdm_pcm_ctrl_irq_en(uintptr_t base);
void pdm_pcm_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t pdm_pcm_estado_desb(uintptr_t base);
void pdm_pcm_borra_estado_desb(uintptr_t base);
uint32_t pdm_pcm_estado_ocupacion(uintptr_t base);
uint32_t pdm_pcm_diezmado_valor(uintptr_t base);

#endif
