/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 55a-conv2d: Extractor convolucional de MNIST. Igual en cualquier procesador: solo cambia la base. */
#ifndef CNN_H
#define CNN_H
#include <stdint.h>

#define CNN_TAMANO 0x10u
#define CNN_ID 0x55A00100u

/* ID: Identificador: 55A, versión 1.0 */
#define CNN_ID_OFS 0x00u
#define CNN_ID_RESET 0x55A00100u

/* CTRL: Control */
#define CNN_CTRL_OFS 0x04u
#define CNN_CTRL_IRQ_EN_POS 0u
#define CNN_CTRL_IRQ_EN_MSK 0x00000001u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define CNN_ESTADO_OFS 0x08u
#define CNN_ESTADO_CAR_POS 0u
#define CNN_ESTADO_CAR_MSK 0x00000001u
#define CNN_ESTADO_DESB_POS 1u
#define CNN_ESTADO_DESB_MSK 0x00000002u

/* OCUPACION: Palabras en el FIFO de salida */
#define CNN_OCUPACION_OFS 0x0Cu
#define CNN_OCUPACION_VALOR_POS 0u
#define CNN_OCUPACION_VALOR_MSK 0x0000003Fu

/* acceso: base es la dirección del periférico para el procesador */
#define CNN_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define CNN_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define CNN_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un cnn de esta versión; -1 si no */
int cnn_comprueba(uintptr_t base);
uint32_t cnn_ctrl_irq_en(uintptr_t base);
void cnn_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t cnn_estado_car(uintptr_t base);
void cnn_borra_estado_car(uintptr_t base);
uint32_t cnn_estado_desb(uintptr_t base);
void cnn_borra_estado_desb(uintptr_t base);
uint32_t cnn_ocupacion_valor(uintptr_t base);

#endif
