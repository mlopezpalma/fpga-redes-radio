/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 57a-mlp-hls4ml: Red densa 64-16-10 de hls4ml. Igual en cualquier procesador: solo cambia la base. */
#ifndef MLP_HLS4ML_H
#define MLP_HLS4ML_H
#include <stdint.h>

#define MLP_HLS4ML_TAMANO 0x20u
#define MLP_HLS4ML_ID 0x57A00100u

/* ID: Identificador: 57A, versión 1.0 */
#define MLP_HLS4ML_ID_OFS 0x00u
#define MLP_HLS4ML_ID_RESET 0x57A00100u

/* FORMA: Forma de la red */
#define MLP_HLS4ML_FORMA_OFS 0x04u
#define MLP_HLS4ML_FORMA_RESET 0x00000015u
#define MLP_HLS4ML_FORMA_BZ_POS 0u
#define MLP_HLS4ML_FORMA_BZ_MSK 0x000000FFu

/* CTRL: Control */
#define MLP_HLS4ML_CTRL_OFS 0x08u
#define MLP_HLS4ML_CTRL_IRQ_EN_POS 0u
#define MLP_HLS4ML_CTRL_IRQ_EN_MSK 0x00000001u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define MLP_HLS4ML_ESTADO_OFS 0x0Cu
#define MLP_HLS4ML_ESTADO_RES_POS 0u
#define MLP_HLS4ML_ESTADO_RES_MSK 0x00000001u
#define MLP_HLS4ML_ESTADO_DESB_POS 1u
#define MLP_HLS4ML_ESTADO_DESB_MSK 0x00000002u

/* OCUPACION: Resultados en el FIFO de salida */
#define MLP_HLS4ML_OCUPACION_OFS 0x10u
#define MLP_HLS4ML_OCUPACION_VALOR_POS 0u
#define MLP_HLS4ML_OCUPACION_VALOR_MSK 0x00000007u

/* acceso: base es la dirección del periférico para el procesador */
#define MLP_HLS4ML_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define MLP_HLS4ML_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define MLP_HLS4ML_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un mlp_hls4ml de esta versión; -1 si no */
int mlp_hls4ml_comprueba(uintptr_t base);
uint32_t mlp_hls4ml_forma_bz(uintptr_t base);
uint32_t mlp_hls4ml_ctrl_irq_en(uintptr_t base);
void mlp_hls4ml_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t mlp_hls4ml_estado_res(uintptr_t base);
void mlp_hls4ml_borra_estado_res(uintptr_t base);
uint32_t mlp_hls4ml_estado_desb(uintptr_t base);
void mlp_hls4ml_borra_estado_desb(uintptr_t base);
uint32_t mlp_hls4ml_ocupacion_valor(uintptr_t base);

#endif
