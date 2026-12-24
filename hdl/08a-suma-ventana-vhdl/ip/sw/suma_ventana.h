/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 08a-suma-ventana-vhdl: Suma de ventana de 8 muestras (VHDL). Igual en cualquier procesador: solo cambia la base. */
#ifndef SUMA_VENTANA_H
#define SUMA_VENTANA_H
#include <stdint.h>

#define SUMA_VENTANA_TAMANO 0x10u
#define SUMA_VENTANA_ID 0x08A00100u

/* ID: Identificador: 08A, versión 1.0 */
#define SUMA_VENTANA_ID_OFS 0x00u
#define SUMA_VENTANA_ID_RESET 0x08A00100u

/* FORMA: Parámetros del núcleo */
#define SUMA_VENTANA_FORMA_OFS 0x04u
#define SUMA_VENTANA_FORMA_RESET 0x0002080Cu
#define SUMA_VENTANA_FORMA_W_POS 0u
#define SUMA_VENTANA_FORMA_W_MSK 0x000000FFu
#define SUMA_VENTANA_FORMA_N_POS 8u
#define SUMA_VENTANA_FORMA_N_MSK 0x0000FF00u
#define SUMA_VENTANA_FORMA_ARQ_POS 16u
#define SUMA_VENTANA_FORMA_ARQ_MSK 0x00030000u

/* acceso: base es la dirección del periférico para el procesador */
#define SUMA_VENTANA_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define SUMA_VENTANA_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define SUMA_VENTANA_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un suma_ventana de esta versión; -1 si no */
int suma_ventana_comprueba(uintptr_t base);
uint32_t suma_ventana_forma_w(uintptr_t base);
uint32_t suma_ventana_forma_n(uintptr_t base);
uint32_t suma_ventana_forma_arq(uintptr_t base);

#endif
