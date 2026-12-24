/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 47b-gardner: Recuperación de reloj de Gardner. Igual en cualquier procesador: solo cambia la base. */
#ifndef GARDNER_H
#define GARDNER_H
#include <stdint.h>

#define GARDNER_TAMANO 0x10u
#define GARDNER_ID 0x47B00100u

/* ID: Identificador: 47B, versión 1.0 */
#define GARDNER_ID_OFS 0x00u
#define GARDNER_ID_RESET 0x47B00100u

/* ERR: Salida del detector de Gardner del último símbolo, con signo */
#define GARDNER_ERR_OFS 0x04u

/* PASO: Fracción de símbolo por muestra (2^F = 1 símbolo) */
#define GARDNER_PASO_OFS 0x08u
#define GARDNER_PASO_VALOR_POS 0u
#define GARDNER_PASO_VALOR_MSK 0x0000FFFFu

/* ESTADO: Estado del flujo de salida */
#define GARDNER_ESTADO_OFS 0x0Cu
#define GARDNER_ESTADO_OCUPACION_POS 0u
#define GARDNER_ESTADO_OCUPACION_MSK 0x0000007Fu
#define GARDNER_ESTADO_DESB_POS 8u
#define GARDNER_ESTADO_DESB_MSK 0x00000100u

/* acceso: base es la dirección del periférico para el procesador */
#define GARDNER_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define GARDNER_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define GARDNER_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un gardner de esta versión; -1 si no */
int gardner_comprueba(uintptr_t base);
uint32_t gardner_err_valor(uintptr_t base);
uint32_t gardner_paso_valor(uintptr_t base);
uint32_t gardner_estado_ocupacion(uintptr_t base);
uint32_t gardner_estado_desb(uintptr_t base);
void gardner_borra_estado_desb(uintptr_t base);

#endif
