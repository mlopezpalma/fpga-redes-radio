/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 56a-bnn: Red binaria 784-128-10 para MNIST. Igual en cualquier procesador: solo cambia la base. */
#ifndef BNN_H
#define BNN_H
#include <stdint.h>

#define BNN_TAMANO 0x20u
#define BNN_ID 0x56A00100u

/* ID: Identificador: 56A, versión 1.0 */
#define BNN_ID_OFS 0x00u
#define BNN_ID_RESET 0x56A00100u

/* FORMA: Forma de la red */
#define BNN_FORMA_OFS 0x04u
#define BNN_FORMA_RESET 0x0A800310u
#define BNN_FORMA_N0_POS 0u
#define BNN_FORMA_N0_MSK 0x0000FFFFu
#define BNN_FORMA_N1_POS 16u
#define BNN_FORMA_N1_MSK 0x00FF0000u
#define BNN_FORMA_N2_POS 24u
#define BNN_FORMA_N2_MSK 0xFF000000u

/* CTRL: Control */
#define BNN_CTRL_OFS 0x08u
#define BNN_CTRL_IRQ_EN_POS 0u
#define BNN_CTRL_IRQ_EN_MSK 0x00000001u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define BNN_ESTADO_OFS 0x0Cu
#define BNN_ESTADO_RES_POS 0u
#define BNN_ESTADO_RES_MSK 0x00000001u
#define BNN_ESTADO_DESB_POS 1u
#define BNN_ESTADO_DESB_MSK 0x00000002u
#define BNN_ESTADO_LISTO_POS 2u
#define BNN_ESTADO_LISTO_MSK 0x00000004u

/* OCUPACION: Resultados en el FIFO de salida */
#define BNN_OCUPACION_OFS 0x10u
#define BNN_OCUPACION_VALOR_POS 0u
#define BNN_OCUPACION_VALOR_MSK 0x00000007u

/* acceso: base es la dirección del periférico para el procesador */
#define BNN_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define BNN_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define BNN_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un bnn de esta versión; -1 si no */
int bnn_comprueba(uintptr_t base);
uint32_t bnn_forma_n0(uintptr_t base);
uint32_t bnn_forma_n1(uintptr_t base);
uint32_t bnn_forma_n2(uintptr_t base);
uint32_t bnn_ctrl_irq_en(uintptr_t base);
void bnn_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t bnn_estado_res(uintptr_t base);
void bnn_borra_estado_res(uintptr_t base);
uint32_t bnn_estado_desb(uintptr_t base);
void bnn_borra_estado_desb(uintptr_t base);
uint32_t bnn_estado_listo(uintptr_t base);
uint32_t bnn_ocupacion_valor(uintptr_t base);

#endif
