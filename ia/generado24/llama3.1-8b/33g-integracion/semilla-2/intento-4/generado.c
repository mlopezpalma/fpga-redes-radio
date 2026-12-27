#include <stdint.h>
#include <math.h>

#ifndef ECUALIZACION_H
#define ECUALIZACION_H
#include <stdint.h>

// ... (cabecera original)

// Declaraciones de las funciones de acceso a los registros
uint32_t ECUALIZACION_REG(uintptr_t base, uint32_t ofs);
void ecualizacion_pon_ctrl_modo(uintptr_t base, uint32_t v);
uint32_t ecualizacion_ctrl_modo(uintptr_t base);
uint32_t ecualizacion_estado_imagen(uintptr_t base);
void ecualizacion_borra_estado_imagen(uintptr_t base);
uint32_t ecualizacion_estado_listo(uintptr_t base);
uint32_t ECUALIZACION_TABLA_DIR(uintptr_t base);
void ecualizacion_pon_tabla_dir(uintptr_t base, uint32_t v);
uint32_t ecualizacion_tabla_dato(uintptr_t base);
void ecualizacion_pon_tabla_dato(uintptr_t base, uint32_t v);
void ecualizacion_dispara_tabla_esc(uintptr_t base);

#endif

int ecualizacion_comprueba(uintptr_t base) {
    uint32_t id = ECUALIZACION_REG(base, ECUALIZACION_ID_OFS);
    return (id == ECUALIZACION_ID_RESET) ? 0 : -1;
}

void ecualizacion_gamma(uintptr_t base, double g) {
    if (ecualizacion_comprueba(base) != 0)
        return;

    uint32_t modo = ECUALIZACION_CTRL_MODO(ECUALIZACION_REG(base, ECUALIZACION_CTRL_OFS));
    ecualizacion_pon_ctrl_modo(base, 1);

    while (ECUALIZACION_ESTADO_LISTO(base) == 0);
    for (uint8_t k = 0; k < 256; k++) {
        uint32_t tabla_dato = round(255 * pow(k / 255.0, g));
        ecualizacion_pon_tabla_dato(base, tabla_dato);
        ecualizacion_dispara_tabla_esc(base);
    }
}

void ecualizacion_automatica(uintptr_t base) {
    uint32_t modo = ECUALIZACION_CTRL_MODO(ECUALIZACION_REG(base, ECUALIZACION_CTRL_OFS));
    ecualizacion_pon_ctrl_modo(base, 0);

    ecualizacion_borra_estado_imagen(base);
}

// Definiciones de las funciones de acceso a los registros
uint32_t ECUALIZACION_REG(uintptr_t base, uint32_t ofs) {
    return *(volatile uint32_t *)((uintptr_t)(base) + (ofs));
}

void ecualizacion_pon_ctrl_modo(uintptr_t base, uint32_t v) {
    ECUALIZACION_REG(base, ECUALIZACION_CTRL_OFS) = v;
}

uint32_t ecualizacion_ctrl_modo(uintptr_t base) {
    return ECUALIZACION_CAMPO(ECUALIZACION_REG(base, ECUALIZACION_CTRL_OFS), ECUALIZACION_CTRL_MODO_MSK);
}

uint32_t ecualizacion_estado_imagen(uintptr_t base) {
    return ECUALIZACION_CAMPO(ECUALIZACION_REG(base, ECUALIZACION_ESTADO_OFS), ECUALIZACION_ESTADO_IMAGEN_MSK);
}

void ecualizacion_borra_estado_imagen(uintptr_t base) {
    ECUALIZACION_REG(base, ECUALIZACION_ESTADO_OFS) = 1;
}

uint32_t ecualizacion_estado_listo(uintptr_t base) {
    return ECUALIZACION_CAMPO(ECUALIZACION_REG(base, ECUALIZACION_ESTADO_OFS), ECUALIZACION_ESTADO_LISTO_MSK);
}

uint32_t ECUALIZACION_TABLA_DIR(uintptr_t base) {
    return ECUALIZACION_CAMPO(ECUALIZACION_REG(base, ECUALIZACION_TABLA_OFS), ECUALIZACION_TABLA_DIR_MSK);
}

void ecualizacion_pon_tabla_dir(uintptr_t base, uint32_t v) {
    ECUALIZACION_REG(base, ECUALIZACION_TABLA_OFS) = v;
}

uint32_t ecualizacion_tabla_dato(uintptr_t base) {
    return ECUALIZACION_CAMPO(ECUALIZACION_REG(base, ECUALIZACION_TABLA_OFS), ECUALIZACION_TABLA_DATO_MSK);
}

void ecualizacion_pon_tabla_dato(uintptr_t base, uint32_t v) {
    ECUALIZACION_REG(base, ECUALIZACION_TABLA_OFS) = v;
}

void ecualizacion_dispara_tabla_esc(uintptr_t base) {
    ECUALIZACION_REG(base, ECUALIZACION_TABLA_OFS) |= ECUALIZACION_TABLA_ESC_MSK;
}
