#include <stdint.h>
#include <stdio.h>

#define ADSB_TAMANO 0x20u
#define ADSB_ID 0x50A00100u

/* ID: Identificador: 50A, versión 1.0 */
#define ADSB_ID_OFS 0x00u
#define ADSB_ID_RESET 0x50A00100u

/* UMBRAL: Suma mínima de los cuatro pulsos del preámbulo */
#define ADSB_UMBRAL_OFS 0x04u
#define ADSB_UMBRAL_RESET 0x00000078u
#define ADSB_UMBRAL_VALOR_POS 0u
#define ADSB_UMBRAL_VALOR_MSK 0x00003FFFu

/* CTRL: Control */
#define ADSB_CTRL_OFS 0x08u
#define ADSB_CTRL_IRQ_EN_POS 0u
#define ADSB_CTRL_IRQ_EN_MSK 0x00000001u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define ADSB_ESTADO_OFS 0x0Cu
#define ADSB_ESTADO_MSG_POS 0u
#define ADSB_ESTADO_MSG_MSK 0x00000001u
#define ADSB_ESTADO_DESB_POS 1u
#define ADSB_ESTADO_DESB_MSK 0x00000002u

/* OCUPACION: Mensajes en el FIFO de salida */
#define ADSB_OCUPACION_OFS 0x10u
#define ADSB_OCUPACION_VALOR_POS 0u
#define ADSB_OCUPACION_VALOR_MSK 0x0000000Fu

/* acceso: base es la dirección del periférico para el procesador */
#define ADSB_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define ADSB_CAMPO(v, c) (((v) >> (c##_POS)) & (c##_MSK))
#define ADSB_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* Funciones de acceso a los campos */
int adsb_comprueba(uintptr_t base) {
    uint32_t id = ADSB_REG(base, ADSB_ID_OFS);
    return (id == ADSB_ID_RESET) ? 0 : -1;
}

uint32_t adsb_umbral_valor(uintptr_t base) {
    uint32_t v = ADSB_REG(base, ADSB_UMBRAL_OFS);
    return ((v >> ADSB_UMBRAL_VALOR_POS) & ADSB_UMBRAL_VALOR_MSK);
}

void adsb_pon_umbral_valor(uintptr_t base, uint32_t v) {
    ADSB_REG(base, ADSB_UMBRAL_OFS) = (ADSB_PON(ADSB_UMBRAL_VALOR_POS, v));
}

uint32_t adsb_ctrl_irq_en(uintptr_t base) {
    uint32_t v = ADSB_REG(base, ADSB_CTRL_OFS);
    return ((v >> ADSB_CTRL_IRQ_EN_POS) & ADSB_CTRL_IRQ_EN_MSK);
}

void adsb_pon_ctrl_irq_en(uintptr_t base, uint32_t v) {
    ADSB_REG(base, ADSB_CTRL_OFS) = (ADSB_PON(ADSB_CTRL_IRQ_EN_POS, v));
}

uint32_t adsb_estado_msg(uintptr_t base) {
    uint32_t v = ADSB_REG(base, ADSB_ESTADO_OFS);
    return ((v >> ADSB_ESTADO_MSG_POS) & ADSB_ESTADO_MSG_MSK);
}

void adsb_borra_estado_msg(uintptr_t base) {
    ADSB_REG(base, ADSB_ESTADO_OFS) |= (1 << ADSB_ESTADO_MSG_POS);
}

uint32_t adsb_estado_desb(uintptr_t base) {
    uint32_t v = ADSB_REG(base, ADSB_ESTADO_OFS);
    return ((v >> ADSB_ESTADO_DESB_POS) & ADSB_ESTADO_DESB_MSK);
}

void adsb_borra_estado_desb(uintptr_t base) {
    ADSB_REG(base, ADSB_ESTADO_OFS) |= (1 << ADSB_ESTADO_DESB_POS);
}

uint32_t adsb_ocupacion_valor(uintptr_t base) {
    uint32_t v = ADSB_REG(base, ADSB_OCUPACION_OFS);
    return ((v >> ADSB_OCUPACION_VALOR_POS) & ADSB_OCUPACION_VALOR_MSK);
}

/* Funciones del driver */
int adsb_inicia(uintptr_t base, unsigned umbral) {
    if (adsb_comprueba(base)) { /* Comprobamos si el ID es correcto */
        adsb_pon_umbral_valor(base, umbral); /* Ponemos el valor de UMBRAL */
        adsb_borra_estado_msg(base); /* Borramos MSG */
        adsb_borra_estado_desb(base); /* Borramos DESB */
        adsb_pon_ctrl_irq_en(base, 1); /* Ponemos CTRL.IRQ_EN a 1 */
    }
    return -1; /* No se ha podido inicializar el driver */
}

int adsb_atiende(uintptr_t base) {
    uint32_t estado = ADSB_REG(base, ADSB_ESTADO_OFS);
    if (estado & ADSB_ESTADO_DESB_MSK) { /* Si DESB está a 1 lo borramos y devolvemos -1 */
        adsb_borra_estado_desb(base);
        return -1;
    } else if (estado & ADSB_ESTADO_MSG_MSK) { /* Si MSG está a 1 lo borramos y devolvemos la OCUPACION del FIFO */
        adsb_borra_estado_msg(base);
        return adsb_ocupacion_valor(base);
    }
    return 0; /* No hay nada que hacer */
}

int main() {
    uintptr_t base = 0x10000000; /* Simulamos la base del periférico */
    unsigned umbral = 78; /* Valor de UMBRAL */

    adsb_inicia(base, umbral);

    while (1) {
        int resultado = adsb_atiende(base);
        printf("Resultado: %d\n", resultado);
    }

    return 0;
}
