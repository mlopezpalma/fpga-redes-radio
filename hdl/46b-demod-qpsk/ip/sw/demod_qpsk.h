/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 46b-demod-qpsk: Demodulador QPSK con filtro adaptado. Igual en cualquier procesador: solo cambia la base. */
#ifndef DEMOD_QPSK_H
#define DEMOD_QPSK_H
#include <stdint.h>

#define DEMOD_QPSK_TAMANO 0x10u
#define DEMOD_QPSK_ID 0x46B00100u

/* ID: Identificador: 46B, versión 1.0 */
#define DEMOD_QPSK_ID_OFS 0x00u
#define DEMOD_QPSK_ID_RESET 0x46B00100u

/* MUESTRAS: Muestras por símbolo (L) */
#define DEMOD_QPSK_MUESTRAS_OFS 0x04u
#define DEMOD_QPSK_MUESTRAS_RESET 0x00000004u
#define DEMOD_QPSK_MUESTRAS_VALOR_POS 0u
#define DEMOD_QPSK_MUESTRAS_VALOR_MSK 0x000000FFu

/* ESTADO: Estado del flujo de salida */
#define DEMOD_QPSK_ESTADO_OFS 0x08u
#define DEMOD_QPSK_ESTADO_OCUPACION_POS 0u
#define DEMOD_QPSK_ESTADO_OCUPACION_MSK 0x0000001Fu
#define DEMOD_QPSK_ESTADO_DESB_POS 8u
#define DEMOD_QPSK_ESTADO_DESB_MSK 0x00000100u

/* acceso: base es la dirección del periférico para el procesador */
#define DEMOD_QPSK_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define DEMOD_QPSK_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define DEMOD_QPSK_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un demod_qpsk de esta versión; -1 si no */
int demod_qpsk_comprueba(uintptr_t base);
uint32_t demod_qpsk_muestras_valor(uintptr_t base);
uint32_t demod_qpsk_estado_ocupacion(uintptr_t base);
uint32_t demod_qpsk_estado_desb(uintptr_t base);
void demod_qpsk_borra_estado_desb(uintptr_t base);

#endif
