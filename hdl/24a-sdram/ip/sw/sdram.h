/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 24a-sdram: Controlador de SDRAM SDR de 32 bits. Igual en cualquier procesador: solo cambia la base. */
#ifndef SDRAM_H
#define SDRAM_H
#include <stdint.h>

#define SDRAM_TAMANO 0x10u
#define SDRAM_ID 0x24A00100u

/* ID: Identificador: 24A, versión 1.0 */
#define SDRAM_ID_OFS 0x00u
#define SDRAM_ID_RESET 0x24A00100u

/* ESTADO: Estado */
#define SDRAM_ESTADO_OFS 0x04u
#define SDRAM_ESTADO_INICIADA_POS 0u
#define SDRAM_ESTADO_INICIADA_MSK 0x00000001u
#define SDRAM_ESTADO_DESB_POS 1u
#define SDRAM_ESTADO_DESB_MSK 0x00000002u
#define SDRAM_ESTADO_OCUPACION_POS 8u
#define SDRAM_ESTADO_OCUPACION_MSK 0x00007F00u

/* acceso: base es la dirección del periférico para el procesador */
#define SDRAM_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define SDRAM_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define SDRAM_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un sdram de esta versión; -1 si no */
int sdram_comprueba(uintptr_t base);
uint32_t sdram_estado_iniciada(uintptr_t base);
uint32_t sdram_estado_desb(uintptr_t base);
void sdram_borra_estado_desb(uintptr_t base);
uint32_t sdram_estado_ocupacion(uintptr_t base);

#endif
