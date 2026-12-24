/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 39a-clarke-park: Transformadas de Clarke y Park con CORDIC. Igual en cualquier procesador: solo cambia la base. */
#ifndef CLARKE_PARK_H
#define CLARKE_PARK_H
#include <stdint.h>

#define CLARKE_PARK_TAMANO 0x10u
#define CLARKE_PARK_ID 0x39A00100u

/* ID: Identificador: 39A, versión 1.0 */
#define CLARKE_PARK_ID_OFS 0x00u
#define CLARKE_PARK_ID_RESET 0x39A00100u

/* ESTADO: Estado del flujo de salida */
#define CLARKE_PARK_ESTADO_OFS 0x04u
#define CLARKE_PARK_ESTADO_OCUPACION_POS 0u
#define CLARKE_PARK_ESTADO_OCUPACION_MSK 0x0000003Fu
#define CLARKE_PARK_ESTADO_DESB_POS 8u
#define CLARKE_PARK_ESTADO_DESB_MSK 0x00000100u

/* acceso: base es la dirección del periférico para el procesador */
#define CLARKE_PARK_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define CLARKE_PARK_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define CLARKE_PARK_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un clarke_park de esta versión; -1 si no */
int clarke_park_comprueba(uintptr_t base);
uint32_t clarke_park_estado_ocupacion(uintptr_t base);
uint32_t clarke_park_estado_desb(uintptr_t base);
void clarke_park_borra_estado_desb(uintptr_t base);

#endif
