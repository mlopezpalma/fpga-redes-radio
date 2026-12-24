/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 46a-mod-qpsk: Modulador QPSK con raíz de coseno alzado. Igual en cualquier procesador: solo cambia la base. */
#ifndef MOD_QPSK_H
#define MOD_QPSK_H
#include <stdint.h>

#define MOD_QPSK_TAMANO 0x10u
#define MOD_QPSK_ID 0x46A00100u

/* ID: Identificador: 46A, versión 1.0 */
#define MOD_QPSK_ID_OFS 0x00u
#define MOD_QPSK_ID_RESET 0x46A00100u

/* CTRL: Control */
#define MOD_QPSK_CTRL_OFS 0x04u
#define MOD_QPSK_CTRL_EN_POS 0u
#define MOD_QPSK_CTRL_EN_MSK 0x00000001u

/* ESTADO: Estado de los flujos; los w1c se borran escribiendo 1 */
#define MOD_QPSK_ESTADO_OFS 0x08u
#define MOD_QPSK_ESTADO_SUBD_POS 0u
#define MOD_QPSK_ESTADO_SUBD_MSK 0x00000001u
#define MOD_QPSK_ESTADO_DESB_POS 1u
#define MOD_QPSK_ESTADO_DESB_MSK 0x00000002u
#define MOD_QPSK_ESTADO_OCUPACION_POS 8u
#define MOD_QPSK_ESTADO_OCUPACION_MSK 0x00007F00u

/* acceso: base es la dirección del periférico para el procesador */
#define MOD_QPSK_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define MOD_QPSK_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define MOD_QPSK_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un mod_qpsk de esta versión; -1 si no */
int mod_qpsk_comprueba(uintptr_t base);
uint32_t mod_qpsk_ctrl_en(uintptr_t base);
void mod_qpsk_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t mod_qpsk_estado_subd(uintptr_t base);
void mod_qpsk_borra_estado_subd(uintptr_t base);
uint32_t mod_qpsk_estado_desb(uintptr_t base);
void mod_qpsk_borra_estado_desb(uintptr_t base);
uint32_t mod_qpsk_estado_ocupacion(uintptr_t base);

#endif
