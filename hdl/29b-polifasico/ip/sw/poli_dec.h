/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 29b-polifasico: FIR polifásico diezmador por 2. Igual en cualquier procesador: solo cambia la base. */
#ifndef POLI_DEC_H
#define POLI_DEC_H
#include <stdint.h>

#define POLI_DEC_TAMANO 0x10u
#define POLI_DEC_ID 0x29B00100u

/* ID: Identificador: 29B, versión 1.0 */
#define POLI_DEC_ID_OFS 0x00u
#define POLI_DEC_ID_RESET 0x29B00100u

/* FORMA: Forma del filtro */
#define POLI_DEC_FORMA_OFS 0x04u
#define POLI_DEC_FORMA_RESET 0x00000228u
#define POLI_DEC_FORMA_TOMAS_POS 0u
#define POLI_DEC_FORMA_TOMAS_MSK 0x000000FFu
#define POLI_DEC_FORMA_D_POS 8u
#define POLI_DEC_FORMA_D_MSK 0x00000F00u

/* ESTADO: Estado del flujo de salida */
#define POLI_DEC_ESTADO_OFS 0x08u
#define POLI_DEC_ESTADO_OCUPACION_POS 0u
#define POLI_DEC_ESTADO_OCUPACION_MSK 0x0000001Fu

/* acceso: base es la dirección del periférico para el procesador */
#define POLI_DEC_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define POLI_DEC_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define POLI_DEC_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un poli_dec de esta versión; -1 si no */
int poli_dec_comprueba(uintptr_t base);
uint32_t poli_dec_forma_tomas(uintptr_t base);
uint32_t poli_dec_forma_d(uintptr_t base);
uint32_t poli_dec_estado_ocupacion(uintptr_t base);

#endif
