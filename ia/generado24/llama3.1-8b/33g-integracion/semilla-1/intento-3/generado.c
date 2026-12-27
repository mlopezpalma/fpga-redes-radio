#include <stdio.h>
#include <math.h>
#include <stdint.h>

#define ECUALIZACION_ID 0x33100100u
#define ECUALIZACION_CTRL_MODO_POS 0u
#define ECUALIZACION_CTRL_IRQ_EN_POS 1u

int ecualizacion_comprueba(uintptr_t base) {
    uint32_t id = ECUALIZACION_REG(base, ECUALIZACION_ID_OFS);
    return (id == ECUALIZACION_ID_RESET) ? -1 : 0;
}

void ecualizacion_pon_ctrl_modo(uintptr_t base, uint32_t v) {
    ECUALIZACION_REG(base, ECUALIZACION_CTRL_OFS) = v;
}

uint32_t ecualizacion_estado_listo(uintptr_t base) {
    return ECUALIZACION_CAMPO(ECUALIZACION_REG(base, ECUALIZACION_ESTADO_OFS), ECUALIZACION_ESTADO_LISTO);
}

void ecualizacion_pon_tabla_dir(uintptr_t base, uint32_t v) {
    ECUALIZACION_REG(base, ECUALIZACION_TABLA_OFS) = v;
}

uint32_t ecualizacion_tabla_dato(uintptr_t base) {
    return ECUALIZACION_CAMPO(ECUALIZACION_REG(base, ECUALIZACION_TABLA_OFS), ECUALIZACION_TABLA_DATO);
}

void ecualizacion_dispara_tabla_esc(uintptr_t base) {
    ECUALIZACION_REG(base, ECUALIZACION_TABLA_OFS) |= ECUALIZACION_TABLA_ESC_MSK;
}

uint32_t ecualizacion_tamano_ancho(uintptr_t base) {
    return ECUALIZACION_CAMPO(ECUALIZACION_REG(base, ECUALIZACION_TAMANO_OFS), ECUALIZACION_TAMANO_ANCHO);
}

uint32_t ecualizacion_tamano_alto(uintptr_t base) {
    return ECUALIZACION_CAMPO(ECUALIZACION_REG(base, ECUALIZACION_TAMANO_OFS), ECUALIZACION_TAMANO_ALTO);
}

void ecualizacion_pon_tabla_dato(uintptr_t base, uint32_t v) {
    ECUALIZACION_REG(base, ECUALIZACION_TABLA_OFS) = v;
}

int ecualizacion_gamma(uintptr_t base, double g) {
    if (ecualizacion_comprueba(base) == -1) return -1;

    uint32_t modo = ecualizacion_ctrl_modo(base);
    if (modo != 0) {
        printf("Error: MODO no es 0\n");
        return -1;
    }

    ecualizacion_pon_ctrl_modo(base, ECUALIZACION_PON(ECUALIZACION_CTRL_MODO_POS, 1));

    while (ecualizacion_estado_listo(base) != 1) {
        // Esperar a que ESTADO.LISTO valga 1
    }

    uint32_t tamano_ancho = ecualizacion_tamano_ancho(base);
    uint32_t tamano_alto = ecualizacion_tamano_alto(base);

    for (uint32_t k = 0; k < 256; k++) {
        double t = pow((double)k / 255, g) * 255;
        uint32_t dato = round(t);
        ecualizacion_pon_tabla_dato(base, ECUALIZACION_PON(ECUALIZACION_TABLA_DATO_POS, dato));
        ecualizacion_dispara_tabla_esc(base);
    }

    return 0;
}

void ecualizacion_automatica(uintptr_t base) {
    uint32_t modo = ecualizacion_ctrl_modo(base);
    if (modo != 1) {
        printf("Error: MODO no es 1\n");
        return;
    }

    ecualizacion_borra_estado_imagen(base);

    ecualizacion_pon_ctrl_irq_en(base, ECUALIZACION_PON(ECUALIZACION_CTRL_IRQ_EN_POS, 1));
}

void ecualizacion_borra_estado_imagen(uintptr_t base) {
    ECUALIZACION_REG(base, ECUALIZACION_ESTADO_OFS) = (ECUALIZACION_REG(base, ECUALIZACION_ESTADO_OFS) & ~ECUALIZACION_ESTADO_IMAGEN_MSK) | ECUALIZACION_ESTADO_IMAGEN_MSK;
}

void ecualizacion_pon_ctrl_irq_en(uintptr_t base, uint32_t v) {
    ECUALIZACION_REG(base, ECUALIZACION_CTRL_OFS) = (ECUALIZACION_REG(base, ECUALIZACION_CTRL_OFS) & ~ECUALIZACION_CTRL_IRQ_EN_MSK) | ECUALIZACION_PON(ECUALIZACION_CTRL_IRQ_EN_POS, v);
}
