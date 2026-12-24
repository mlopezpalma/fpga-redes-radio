/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 29a-cic: CIC diezmador por 16. Igual en cualquier procesador: solo cambia la base. */
#ifndef CIC_H
#define CIC_H
#include <stdint.h>

#define CIC_TAMANO 0x10u
#define CIC_ID 0x29A00100u

/* ID: Identificador: 29A, versión 1.0 */
#define CIC_ID_OFS 0x00u
#define CIC_ID_RESET 0x29A00100u

/* FORMA: Forma del filtro */
#define CIC_FORMA_OFS 0x04u
#define CIC_FORMA_RESET 0x00001410u
#define CIC_FORMA_R_POS 0u
#define CIC_FORMA_R_MSK 0x000000FFu
#define CIC_FORMA_N_POS 8u
#define CIC_FORMA_N_MSK 0x00000F00u
#define CIC_FORMA_M_POS 12u
#define CIC_FORMA_M_MSK 0x0000F000u

/* ESTADO: Estado del flujo de salida */
#define CIC_ESTADO_OFS 0x08u
#define CIC_ESTADO_OCUPACION_POS 0u
#define CIC_ESTADO_OCUPACION_MSK 0x0000001Fu

/* acceso: base es la dirección del periférico para el procesador */
#define CIC_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define CIC_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define CIC_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un cic de esta versión; -1 si no */
int cic_comprueba(uintptr_t base);
uint32_t cic_forma_r(uintptr_t base);
uint32_t cic_forma_n(uintptr_t base);
uint32_t cic_forma_m(uintptr_t base);
uint32_t cic_estado_ocupacion(uintptr_t base);

#endif
