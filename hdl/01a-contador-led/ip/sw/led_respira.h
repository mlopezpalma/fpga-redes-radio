/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 01a-contador-led: LED que parpadea y LED que respira. Igual en cualquier procesador: solo cambia la base. */
#ifndef LED_RESPIRA_H
#define LED_RESPIRA_H
#include <stdint.h>

#define LED_RESPIRA_TAMANO 0x10u
#define LED_RESPIRA_ID 0x01A00100u

/* ID: Identificador: 01A, versión 1.0 */
#define LED_RESPIRA_ID_OFS 0x00u
#define LED_RESPIRA_ID_RESET 0x01A00100u

/* CTRL: Control */
#define LED_RESPIRA_CTRL_OFS 0x04u
#define LED_RESPIRA_CTRL_EN_POS 0u
#define LED_RESPIRA_CTRL_EN_MSK 0x00000001u

/* LED: Estado de los LED */
#define LED_RESPIRA_LED_OFS 0x08u
#define LED_RESPIRA_LED_PARPADEO_POS 0u
#define LED_RESPIRA_LED_PARPADEO_MSK 0x00000001u
#define LED_RESPIRA_LED_RESPIRA_POS 1u
#define LED_RESPIRA_LED_RESPIRA_MSK 0x00000002u

/* acceso: base es la dirección del periférico para el procesador */
#define LED_RESPIRA_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define LED_RESPIRA_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define LED_RESPIRA_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un led_respira de esta versión; -1 si no */
int led_respira_comprueba(uintptr_t base);
uint32_t led_respira_ctrl_en(uintptr_t base);
void led_respira_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t led_respira_led_parpadeo(uintptr_t base);
uint32_t led_respira_led_respira(uintptr_t base);

#endif
