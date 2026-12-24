/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 33c-captura-dvp: Captura del puerto DVP de una cámara. Igual en cualquier procesador: solo cambia la base. */
#ifndef CAPTURA_DVP_H
#define CAPTURA_DVP_H
#include <stdint.h>

#define CAPTURA_DVP_TAMANO 0x10u
#define CAPTURA_DVP_ID 0x33C00100u

/* ID: Identificador: 33C, versión 1.0 */
#define CAPTURA_DVP_ID_OFS 0x00u
#define CAPTURA_DVP_ID_RESET 0x33C00100u

/* ESTADO: Estado del flujo de salida */
#define CAPTURA_DVP_ESTADO_OFS 0x04u
#define CAPTURA_DVP_ESTADO_OCUPACION_POS 0u
#define CAPTURA_DVP_ESTADO_OCUPACION_MSK 0x0000001Fu

/* acceso: base es la dirección del periférico para el procesador */
#define CAPTURA_DVP_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define CAPTURA_DVP_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define CAPTURA_DVP_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un captura_dvp de esta versión; -1 si no */
int captura_dvp_comprueba(uintptr_t base);
uint32_t captura_dvp_estado_ocupacion(uintptr_t base);

#endif
