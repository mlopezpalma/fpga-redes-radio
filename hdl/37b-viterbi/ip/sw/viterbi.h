/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 37b-viterbi: Decodificador de Viterbi K = 7. Igual en cualquier procesador: solo cambia la base. */
#ifndef VITERBI_H
#define VITERBI_H
#include <stdint.h>

#define VITERBI_TAMANO 0x10u
#define VITERBI_ID 0x37B00100u

/* ID: Identificador: 37B, versión 1.0 */
#define VITERBI_ID_OFS 0x00u
#define VITERBI_ID_RESET 0x37B00100u

/* CTRL: Comienzo y fin de trama */
#define VITERBI_CTRL_OFS 0x04u
#define VITERBI_CTRL_INICIO_POS 0u
#define VITERBI_CTRL_INICIO_MSK 0x00000001u
#define VITERBI_CTRL_FIN_POS 1u
#define VITERBI_CTRL_FIN_MSK 0x00000002u

/* ESTADO: Estado */
#define VITERBI_ESTADO_OFS 0x08u
#define VITERBI_ESTADO_OCUPADO_POS 0u
#define VITERBI_ESTADO_OCUPADO_MSK 0x00000001u
#define VITERBI_ESTADO_DESB_POS 1u
#define VITERBI_ESTADO_DESB_MSK 0x00000002u
#define VITERBI_ESTADO_OCUPACION_POS 8u
#define VITERBI_ESTADO_OCUPACION_MSK 0x0003FF00u

/* acceso: base es la dirección del periférico para el procesador */
#define VITERBI_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define VITERBI_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define VITERBI_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un viterbi de esta versión; -1 si no */
int viterbi_comprueba(uintptr_t base);
void viterbi_dispara_ctrl_inicio(uintptr_t base);
void viterbi_dispara_ctrl_fin(uintptr_t base);
uint32_t viterbi_estado_ocupado(uintptr_t base);
uint32_t viterbi_estado_desb(uintptr_t base);
void viterbi_borra_estado_desb(uintptr_t base);
uint32_t viterbi_estado_ocupacion(uintptr_t base);

#endif
