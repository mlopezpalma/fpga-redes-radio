/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 34c-crc: CRC-32 paralelo. Igual en cualquier procesador: solo cambia la base. */
#ifndef CRC_H
#define CRC_H
#include <stdint.h>

#define CRC_TAMANO 0x10u
#define CRC_ID 0x34C00100u

/* ID: Identificador: 34C, versión 1.0 */
#define CRC_ID_OFS 0x00u
#define CRC_ID_RESET 0x34C00100u

/* CTRL: Control */
#define CRC_CTRL_OFS 0x04u
#define CRC_CTRL_INICIO_POS 0u
#define CRC_CTRL_INICIO_MSK 0x00000001u

/* CRC: CRC de lo recibido desde INICIO (con XOROUT) */
#define CRC_CRC_OFS 0x08u

/* ESTADO: Estado */
#define CRC_ESTADO_OFS 0x0Cu
#define CRC_ESTADO_RESIDUO_OK_POS 0u
#define CRC_ESTADO_RESIDUO_OK_MSK 0x00000001u

/* acceso: base es la dirección del periférico para el procesador */
#define CRC_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define CRC_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define CRC_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un crc de esta versión; -1 si no */
int crc_comprueba(uintptr_t base);
void crc_dispara_ctrl_inicio(uintptr_t base);
uint32_t crc_crc_valor(uintptr_t base);
uint32_t crc_estado_residuo_ok(uintptr_t base);

#endif
