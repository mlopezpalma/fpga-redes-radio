/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 02a-mac: Multiplicador-acumulador de 16 × 16 bits. Igual en cualquier procesador: solo cambia la base. */
#ifndef MAC_H
#define MAC_H
#include <stdint.h>

#define MAC_TAMANO 0x10u
#define MAC_ID 0x02A00100u

/* ID: Identificador: 02A, versión 1.0 */
#define MAC_ID_OFS 0x00u
#define MAC_ID_RESET 0x02A00100u

/* FORMA: Anchos del núcleo */
#define MAC_FORMA_OFS 0x04u
#define MAC_FORMA_RESET 0x00281010u
#define MAC_FORMA_WA_POS 0u
#define MAC_FORMA_WA_MSK 0x000000FFu
#define MAC_FORMA_WB_POS 8u
#define MAC_FORMA_WB_MSK 0x0000FF00u
#define MAC_FORMA_WACC_POS 16u
#define MAC_FORMA_WACC_MSK 0x00FF0000u

/* ESTADO: Estado del flujo de salida */
#define MAC_ESTADO_OFS 0x08u
#define MAC_ESTADO_OCUPACION_POS 0u
#define MAC_ESTADO_OCUPACION_MSK 0x0000001Fu

/* acceso: base es la dirección del periférico para el procesador */
#define MAC_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define MAC_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define MAC_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un mac de esta versión; -1 si no */
int mac_comprueba(uintptr_t base);
uint32_t mac_forma_wa(uintptr_t base);
uint32_t mac_forma_wb(uintptr_t base);
uint32_t mac_forma_wacc(uintptr_t base);
uint32_t mac_estado_ocupacion(uintptr_t base);

#endif
