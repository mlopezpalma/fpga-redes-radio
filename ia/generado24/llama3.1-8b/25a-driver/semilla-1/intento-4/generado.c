#ifndef SIGMA_DELTA_H
#define SIGMA_DELTA_H
#include <stdint.h>

#define SIGMA_DELTA_TAMANO 0x10u
#define SIGMA_DELTA_ID 0x25A00100u

/* ID: Identificador: 25A, versión 1.0 */
#define SIGMA_DELTA_ID_OFS 0x00u
#define SIGMA_DELTA_ID_RESET 0x25A00100u

/* CTRL: Control */
#define SIGMA_DELTA_CTRL_OFS 0x04u
#define SIGMA_DELTA_CTRL_EN_POS 0u
#define SIGMA_DELTA_CTRL_EN_MSK 0x00000001u

/* MUESTRA: Muestra con signo que se convierte (complemento a 2) */
#define SIGMA_DELTA_MUESTRA_OFS 0x08u
#define SIGMA_DELTA_MUESTRA_VALOR_POS 0u
#define SIGMA_DELTA_MUESTRA_VALOR_MSK 0x0000FFFFu

/* ORDEN: Orden del modulador */
#define SIGMA_DELTA_ORDEN_OFS 0x0Cu
#define SIGMA_DELTA_ORDEN_RESET 0x00000002u
#define SIGMA_DELTA_ORDEN_VALOR_POS 0u
#define SIGMA_DELTA_ORDEN_VALOR_MSK 0x00000003u

/* acceso: base es la dirección del periférico para el procesador */
#define SIGMA_DELTA_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define SIGMA_DELTA_CAMPO(v, c) (((v) & (c##_MSK)) >> (c##_POS))
#define SIGMA_DELTA_PON(c, x) (((uint32_t)(x) << ((c##_POS))) & ((c##_MSK)))

/* 0 si en base hay un sigma_delta de esta versión; -1 si no */
int sigma_delta_comprueba(uintptr_t base);
uint32_t sigma_delta_ctrl_en(uintptr_t base);
void sigma_delta_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t sigma_delta_muestra_valor(uintptr_t base);
void sigma_delta_pon_muestra_valor(uintptr_t base, uint32_t v);
uint32_t sigma_delta_orden_valor(uintptr_t base);

#endif

#include <stdint.h>

// Comprueba si hay una sigma_delta en base con ID correcto
int sd_comprueba(uintptr_t base) {
    uint32_t id = SIGMA_DELTA_REG(base, SIGMA_DELTA_ID_OFS);
    return (id == SIGMA_DELTA_ID_RESET) ? 0 : -1;
}

// Pone CTRL.EN a 1
void sd_inicia(uintptr_t base) {
    if (sd_comprueba(base) != 0) {
        // No hay una sigma_delta en esta base, no hacer nada
        return;
    }
    uint32_t ctrl = SIGMA_DELTA_REG(base, SIGMA_DELTA_CTRL_OFS);
    ctrl |= SIGMA_DELTA_PON(SIGMA_DELTA_CTRL_EN_MSK, 1);
    SIGMA_DELTA_REG(base, SIGMA_DELTA_CTRL_OFS) = ctrl;
}

// Escribe la muestra en MUESTRA
void sd_pon(uintptr_t base, int16_t x) {
    uint32_t muestra = (uint32_t)x & SIGMA_DELTA_MUESTRA_VALOR_MSK;
    SIGMA_DELTA_REG(base, SIGMA_DELTA_MUESTRA_OFS) = muestra;
}

// Recorre una tabla de un periodo llamando a espera() entre muestras
void sd_tono(uintptr_t base, const int16_t *tabla, int n, void (*espera)(void)) {
    uint32_t orden = SIGMA_DELTA_REG(base, SIGMA_DELTA_ORDEN_OFS);
    for (int i = 0; i < n; ++i) {
        sd_pon(base, tabla[i]);
        espera();
        // Actualizar el orden para que se ejecute la siguiente muestra
        orden++;
        if (orden > SIGMA_DELTA_ORDEN_VALOR_MSK) {
            orden = 0;
        }
        SIGMA_DELTA_REG(base, SIGMA_DELTA_ORDEN_OFS) = orden;
    }
}
