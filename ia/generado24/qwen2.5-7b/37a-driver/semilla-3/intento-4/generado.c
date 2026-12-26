#include <stdint.h>

// Declaración de las variables globales
volatile uint32_t secded_simples = 0;
volatile uint32_t secded_dobles = 0;
volatile uint32_t secded_desbordes = 0;

uint32_t secded_ultimo_sindrome = 0; // Declaración de la variable global

// Definición de la función SECDED_CAMPO
#define SECDED_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)

int secded_inicia(uintptr_t base) {
    uint32_t id = SECDED_REG(base, SECDED_ID_OFS);
    if (id != SECDED_ID_RESET) return -1;
    uint32_t ctrl = SECDED_REG(base, SECDED_CTRL_OFS);
    SECDED_REG(base, SECDED_ESTADO_OFS) = 0xFFFFFFFFu; // Borra ESTADO
    SECDED_PON(ctrl, 1); // Habilita IRQ
    SECDED_REG(base, SECDED_CTRL_OFS) = ctrl;
    return 0;
}

void secded_atiende(uintptr_t base) {
    uint32_t estado = SECDED_REG(base, SECDED_ESTADO_OFS);
    if (estado == 0) return; // No hay errores
    volatile uint32_t *globs = &secded_simples;
    volatile uint32_t *doubles = &secded_dobles;
    volatile uint32_t *overflow = &secded_desbordes;
    if (SECDED_CAMPO(estado, SECDED_ESTADO_SIMPLE_MSK)) (*globs)++;
    if (SECDED_CAMPO(estado, SECDED_ESTADO_DOBLE_MSK)) {
        uint32_t sindrome = SECDED_REG(base, SECDED_SINDROME_OFS);
        secded_ultimo_sindrome = sindrome;
        (*doubles)++;
    }
    if (SECDED_CAMPO(estado, SECDED_ESTADO_DESB_PAL_MSK) || SECDED_CAMPO(estado, SECDED_ESTADO_DESB_DEC_MSK)) {
        uint32_t sindrome = SECDED_REG(base, SECDED_SINDROME_OFS);
        secded_ultimo_sindrome = sindrome;
        (*overflow)++;
    }
    SECDED_REG(base, SECDED_ESTADO_OFS) = estado; // Borra bits leídos
}
