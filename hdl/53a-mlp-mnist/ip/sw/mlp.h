/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 53a-mlp-mnist: Red densa 784-32-10 para MNIST. Igual en cualquier procesador: solo cambia la base. */
#ifndef MLP_H
#define MLP_H
#include <stdint.h>

#define MLP_TAMANO 0x20u
#define MLP_ID 0x53A00100u

/* ID: Identificador: 53A, versión 1.0 */
#define MLP_ID_OFS 0x00u
#define MLP_ID_RESET 0x53A00100u

/* FORMA: Forma de la red */
#define MLP_FORMA_OFS 0x04u
#define MLP_FORMA_RESET 0x0A200310u
#define MLP_FORMA_N0_POS 0u
#define MLP_FORMA_N0_MSK 0x0000FFFFu
#define MLP_FORMA_N1_POS 16u
#define MLP_FORMA_N1_MSK 0x00FF0000u
#define MLP_FORMA_N2_POS 24u
#define MLP_FORMA_N2_MSK 0xFF000000u

/* CTRL: Control */
#define MLP_CTRL_OFS 0x08u
#define MLP_CTRL_IRQ_EN_POS 0u
#define MLP_CTRL_IRQ_EN_MSK 0x00000001u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define MLP_ESTADO_OFS 0x0Cu
#define MLP_ESTADO_RES_POS 0u
#define MLP_ESTADO_RES_MSK 0x00000001u
#define MLP_ESTADO_DESB_POS 1u
#define MLP_ESTADO_DESB_MSK 0x00000002u
#define MLP_ESTADO_LISTO_POS 2u
#define MLP_ESTADO_LISTO_MSK 0x00000004u

/* OCUPACION: Resultados en el FIFO de salida */
#define MLP_OCUPACION_OFS 0x10u
#define MLP_OCUPACION_VALOR_POS 0u
#define MLP_OCUPACION_VALOR_MSK 0x00000007u

/* acceso: base es la dirección del periférico para el procesador */
#define MLP_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define MLP_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define MLP_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un mlp de esta versión; -1 si no */
int mlp_comprueba(uintptr_t base);
uint32_t mlp_forma_n0(uintptr_t base);
uint32_t mlp_forma_n1(uintptr_t base);
uint32_t mlp_forma_n2(uintptr_t base);
uint32_t mlp_ctrl_irq_en(uintptr_t base);
void mlp_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t mlp_estado_res(uintptr_t base);
void mlp_borra_estado_res(uintptr_t base);
uint32_t mlp_estado_desb(uintptr_t base);
void mlp_borra_estado_desb(uintptr_t base);
uint32_t mlp_estado_listo(uintptr_t base);
uint32_t mlp_ocupacion_valor(uintptr_t base);

#endif
