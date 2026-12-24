/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 44a-ddc: Receptor digital DDC. Igual en cualquier procesador: solo cambia la base. */
#ifndef DDC_H
#define DDC_H
#include <stdint.h>

#define DDC_TAMANO 0x10u
#define DDC_ID 0x44A00100u

/* ID: Identificador: 44A, versión 1.0 */
#define DDC_ID_OFS 0x00u
#define DDC_ID_RESET 0x44A00100u

/* FCW: Palabra de sintonía del NCO, con signo: f = FCW·f_s/2^32 (tras el reset, f_s/4) */
#define DDC_FCW_OFS 0x04u
#define DDC_FCW_RESET 0x40000000u

/* ESTADO: Estado del flujo de salida */
#define DDC_ESTADO_OFS 0x08u
#define DDC_ESTADO_OCUPACION_POS 0u
#define DDC_ESTADO_OCUPACION_MSK 0x0000001Fu
#define DDC_ESTADO_DESB_POS 8u
#define DDC_ESTADO_DESB_MSK 0x00000100u

/* acceso: base es la dirección del periférico para el procesador */
#define DDC_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define DDC_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define DDC_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un ddc de esta versión; -1 si no */
int ddc_comprueba(uintptr_t base);
uint32_t ddc_fcw_valor(uintptr_t base);
void ddc_pon_fcw_valor(uintptr_t base, uint32_t v);
uint32_t ddc_estado_ocupacion(uintptr_t base);
uint32_t ddc_estado_desb(uintptr_t base);
void ddc_borra_estado_desb(uintptr_t base);

#endif
