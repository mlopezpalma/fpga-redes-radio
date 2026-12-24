/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 36b-alineador: Alineador de comas 8b/10b. Igual en cualquier procesador: solo cambia la base. */
#ifndef ALINEADOR_H
#define ALINEADOR_H
#include <stdint.h>

#define ALINEADOR_TAMANO 0x10u
#define ALINEADOR_ID 0x36B00100u

/* ID: Identificador: 36B, versión 1.0 */
#define ALINEADOR_ID_OFS 0x00u
#define ALINEADOR_ID_RESET 0x36B00100u

/* ESTADO: Estado del alineador */
#define ALINEADOR_ESTADO_OFS 0x04u
#define ALINEADOR_ESTADO_BLOQUEADO_POS 0u
#define ALINEADOR_ESTADO_BLOQUEADO_MSK 0x00000001u
#define ALINEADOR_ESTADO_DESFASE_POS 4u
#define ALINEADOR_ESTADO_DESFASE_MSK 0x000000F0u

/* acceso: base es la dirección del periférico para el procesador */
#define ALINEADOR_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define ALINEADOR_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define ALINEADOR_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un alineador de esta versión; -1 si no */
int alineador_comprueba(uintptr_t base);
uint32_t alineador_estado_bloqueado(uintptr_t base);
uint32_t alineador_estado_desfase(uintptr_t base);

#endif
