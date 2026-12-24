/* GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano. */
/* 44b-sd-lvds: ADC sigma-delta con un receptor LVDS. Igual en cualquier procesador: solo cambia la base. */
#ifndef SD_LVDS_H
#define SD_LVDS_H
#include <stdint.h>

#define SD_LVDS_TAMANO 0x10u
#define SD_LVDS_ID 0x44B00100u

/* ID: Identificador: 44B, versión 1.0 */
#define SD_LVDS_ID_OFS 0x00u
#define SD_LVDS_ID_RESET 0x44B00100u

/* DIEZMADO: Sobremuestreo R: una muestra cada R ciclos */
#define SD_LVDS_DIEZMADO_OFS 0x04u
#define SD_LVDS_DIEZMADO_RESET 0x00000100u
#define SD_LVDS_DIEZMADO_VALOR_POS 0u
#define SD_LVDS_DIEZMADO_VALOR_MSK 0x0000FFFFu

/* ESTADO: Estado del flujo de salida */
#define SD_LVDS_ESTADO_OFS 0x08u
#define SD_LVDS_ESTADO_OCUPACION_POS 0u
#define SD_LVDS_ESTADO_OCUPACION_MSK 0x0000001Fu
#define SD_LVDS_ESTADO_DESB_POS 8u
#define SD_LVDS_ESTADO_DESB_MSK 0x00000100u

/* acceso: base es la dirección del periférico para el procesador */
#define SD_LVDS_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define SD_LVDS_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define SD_LVDS_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un sd_lvds de esta versión; -1 si no */
int sd_lvds_comprueba(uintptr_t base);
uint32_t sd_lvds_diezmado_valor(uintptr_t base);
uint32_t sd_lvds_estado_ocupacion(uintptr_t base);
uint32_t sd_lvds_estado_desb(uintptr_t base);
void sd_lvds_borra_estado_desb(uintptr_t base);

#endif
