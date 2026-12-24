/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 45a-am: Detector de envolvente AM. Igual en cualquier procesador: solo cambia la base. */
#ifndef AM_ENVOLVENTE_H
#define AM_ENVOLVENTE_H
#include <stdint.h>

#define AM_ENVOLVENTE_TAMANO 0x10u
#define AM_ENVOLVENTE_ID 0x45A00100u

/* ID: Identificador: 45A, versión 1.0 */
#define AM_ENVOLVENTE_ID_OFS 0x00u
#define AM_ENVOLVENTE_ID_RESET 0x45A00100u

/* ESTADO: Estado del flujo de salida */
#define AM_ENVOLVENTE_ESTADO_OFS 0x04u
#define AM_ENVOLVENTE_ESTADO_OCUPACION_POS 0u
#define AM_ENVOLVENTE_ESTADO_OCUPACION_MSK 0x0000001Fu
#define AM_ENVOLVENTE_ESTADO_DESB_POS 8u
#define AM_ENVOLVENTE_ESTADO_DESB_MSK 0x00000100u

/* acceso: base es la dirección del periférico para el procesador */
#define AM_ENVOLVENTE_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define AM_ENVOLVENTE_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define AM_ENVOLVENTE_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un am_envolvente de esta versión; -1 si no */
int am_envolvente_comprueba(uintptr_t base);
uint32_t am_envolvente_estado_ocupacion(uintptr_t base);
uint32_t am_envolvente_estado_desb(uintptr_t base);
void am_envolvente_borra_estado_desb(uintptr_t base);

#endif
