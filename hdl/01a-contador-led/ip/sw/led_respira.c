/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "led_respira.h"

int led_respira_comprueba(uintptr_t base)
{
    return LED_RESPIRA_REG(base, LED_RESPIRA_ID_OFS) == LED_RESPIRA_ID ? 0 : -1;
}

uint32_t led_respira_ctrl_en(uintptr_t base)
{
    return LED_RESPIRA_CAMPO(LED_RESPIRA_REG(base, LED_RESPIRA_CTRL_OFS), LED_RESPIRA_CTRL_EN);
}

void led_respira_pon_ctrl_en(uintptr_t base, uint32_t v)
{
    uint32_t r = LED_RESPIRA_REG(base, LED_RESPIRA_CTRL_OFS);   /* un w1c a 1 se borraría */
    LED_RESPIRA_REG(base, LED_RESPIRA_CTRL_OFS) = (r & ~LED_RESPIRA_CTRL_EN_MSK) | LED_RESPIRA_PON(LED_RESPIRA_CTRL_EN, v);
}

uint32_t led_respira_led_parpadeo(uintptr_t base)
{
    return LED_RESPIRA_CAMPO(LED_RESPIRA_REG(base, LED_RESPIRA_LED_OFS), LED_RESPIRA_LED_PARPADEO);
}

uint32_t led_respira_led_respira(uintptr_t base)
{
    return LED_RESPIRA_CAMPO(LED_RESPIRA_REG(base, LED_RESPIRA_LED_OFS), LED_RESPIRA_LED_RESPIRA);
}
