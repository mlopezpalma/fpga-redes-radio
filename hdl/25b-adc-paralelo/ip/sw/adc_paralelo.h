/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 25b-adc-paralelo: Interfaz de ADC paralelo. Igual en cualquier procesador: solo cambia la base. */
#ifndef ADC_PARALELO_H
#define ADC_PARALELO_H
#include <stdint.h>

#define ADC_PARALELO_TAMANO 0x10u
#define ADC_PARALELO_ID 0x25B00100u

/* ID: Identificador: 25B, versión 1.0 */
#define ADC_PARALELO_ID_OFS 0x00u
#define ADC_PARALELO_ID_RESET 0x25B00100u

/* CTRL: Control */
#define ADC_PARALELO_CTRL_OFS 0x04u
#define ADC_PARALELO_CTRL_EN_POS 0u
#define ADC_PARALELO_CTRL_EN_MSK 0x00000001u
#define ADC_PARALELO_CTRL_IRQ_EN_POS 1u
#define ADC_PARALELO_CTRL_IRQ_EN_MSK 0x00000002u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define ADC_PARALELO_ESTADO_OFS 0x08u
#define ADC_PARALELO_ESTADO_DESB_POS 0u
#define ADC_PARALELO_ESTADO_DESB_MSK 0x00000001u
#define ADC_PARALELO_ESTADO_DESB_SUMA_POS 1u
#define ADC_PARALELO_ESTADO_DESB_SUMA_MSK 0x00000002u

/* RECORTES: Muestras con OTR (fuera de rango) desde EN */
#define ADC_PARALELO_RECORTES_OFS 0x0Cu
#define ADC_PARALELO_RECORTES_VALOR_POS 0u
#define ADC_PARALELO_RECORTES_VALOR_MSK 0x0000FFFFu

/* acceso: base es la dirección del periférico para el procesador */
#define ADC_PARALELO_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define ADC_PARALELO_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define ADC_PARALELO_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un adc_paralelo de esta versión; -1 si no */
int adc_paralelo_comprueba(uintptr_t base);
uint32_t adc_paralelo_ctrl_en(uintptr_t base);
void adc_paralelo_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t adc_paralelo_ctrl_irq_en(uintptr_t base);
void adc_paralelo_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t adc_paralelo_estado_desb(uintptr_t base);
void adc_paralelo_borra_estado_desb(uintptr_t base);
uint32_t adc_paralelo_estado_desb_suma(uintptr_t base);
void adc_paralelo_borra_estado_desb_suma(uintptr_t base);
uint32_t adc_paralelo_recortes_valor(uintptr_t base);

#endif
