/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
#include "motor.h"

int motor_comprueba(uintptr_t base)
{
    return MOTOR_REG(base, MOTOR_ID_OFS) == MOTOR_ID ? 0 : -1;
}

uint32_t motor_cfg_dir_valor(uintptr_t base)
{
    return MOTOR_CAMPO(MOTOR_REG(base, MOTOR_CFG_DIR_OFS), MOTOR_CFG_DIR_VALOR);
}

void motor_pon_cfg_dir_valor(uintptr_t base, uint32_t v)
{
    uint32_t r = MOTOR_REG(base, MOTOR_CFG_DIR_OFS);   /* un w1c a 1 se borraría */
    MOTOR_REG(base, MOTOR_CFG_DIR_OFS) = (r & ~MOTOR_CFG_DIR_VALOR_MSK) | MOTOR_PON(MOTOR_CFG_DIR_VALOR, v);
}

uint32_t motor_cfg_dato_valor(uintptr_t base)
{
    return MOTOR_REG(base, MOTOR_CFG_DATO_OFS);
}

void motor_pon_cfg_dato_valor(uintptr_t base, uint32_t v)
{
    MOTOR_REG(base, MOTOR_CFG_DATO_OFS) = v;
}

void motor_dispara_ctrl_we(uintptr_t base)
{
    MOTOR_REG(base, MOTOR_CTRL_OFS) = MOTOR_CTRL_WE_MSK;
}

uint32_t motor_ctrl_irq_en(uintptr_t base)
{
    return MOTOR_CAMPO(MOTOR_REG(base, MOTOR_CTRL_OFS), MOTOR_CTRL_IRQ_EN);
}

void motor_pon_ctrl_irq_en(uintptr_t base, uint32_t v)
{
    uint32_t r = MOTOR_REG(base, MOTOR_CTRL_OFS);   /* un w1c a 1 se borraría */
    MOTOR_REG(base, MOTOR_CTRL_OFS) = (r & ~MOTOR_CTRL_IRQ_EN_MSK) | MOTOR_PON(MOTOR_CTRL_IRQ_EN, v);
}

uint32_t motor_estado_res(uintptr_t base)
{
    return MOTOR_CAMPO(MOTOR_REG(base, MOTOR_ESTADO_OFS), MOTOR_ESTADO_RES);
}

void motor_borra_estado_res(uintptr_t base)
{
    MOTOR_REG(base, MOTOR_ESTADO_OFS) = MOTOR_ESTADO_RES_MSK;
}

uint32_t motor_estado_desb(uintptr_t base)
{
    return MOTOR_CAMPO(MOTOR_REG(base, MOTOR_ESTADO_OFS), MOTOR_ESTADO_DESB);
}

void motor_borra_estado_desb(uintptr_t base)
{
    MOTOR_REG(base, MOTOR_ESTADO_OFS) = MOTOR_ESTADO_DESB_MSK;
}

uint32_t motor_estado_listo(uintptr_t base)
{
    return MOTOR_CAMPO(MOTOR_REG(base, MOTOR_ESTADO_OFS), MOTOR_ESTADO_LISTO);
}
