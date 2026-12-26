#include <stdint.h>
#include <stdio.h>
#include <fcntl.h>
#include <sys/mman.h>

#define GANANCIA_Q_ID 0x04A00100u
#define GANANCIA_Q_CTRL_OFS 0x04u
#define GANANCIA_Q_B_OFS 0x08u
#define GANANCIA_Q_ESTADO_OFS 0x0Cu

int ganancia_q_comprueba(uintptr_t base) {
    uint32_t id = GANANCIA_Q_REG(base, GANANCIA_Q_ID_OFS);
    return (id == GANANCIA_Q_ID) ? 1 : -1;
}

uint32_t ganancia_q_ctrl_modo(uintptr_t base) {
    return GANANCIA_Q_CAMPO(GANANCIA_Q_REG(base, GANANCIA_Q_CTRL_OFS), GANANCIA_Q_CTRL_MODO_POS);
}

void ganancia_q_pon_ctrl_modo(uintptr_t base, uint32_t v) {
    uint32_t valor = (GANANCIA_Q_REG(base, GANANCIA_Q_CTRL_OFS)) | ((v << GANANCIA_Q_CTRL_MODO_POS) & GANANCIA_Q_CTRL_MODO_MSK);
    GANANCIA_Q_REG(base, GANANCIA_Q_CTRL_OFS) = valor;
}

uint32_t ganancia_q_ctrl_sat(uintptr_t base) {
    return GANANCIA_Q_CAMPO(GANANCIA_Q_REG(base, GANANCIA_Q_CTRL_OFS), GANANCIA_Q_CTRL_SAT_POS);
}

void ganancia_q_pon_ctrl_sat(uintptr_t base, uint32_t v) {
    uint32_t valor = (GANANCIA_Q_REG(base, GANANCIA_Q_CTRL_OFS)) | ((v << GANANCIA_Q_CTRL_SAT_POS) & GANANCIA_Q_CTRL_SAT_MSK);
    GANANCIA_Q_REG(base, GANANCIA_Q_CTRL_OFS) = valor;
}

uint32_t ganancia_q_ctrl_irq_en(uintptr_t base) {
    return GANANCIA_Q_CAMPO(GANANCIA_Q_REG(base, GANANCIA_Q_CTRL_OFS), GANANCIA_Q_CTRL_IRQ_EN_POS);
}

void ganancia_q_pon_ctrl_irq_en(uintptr_t base, uint32_t v) {
    uint32_t valor = (GANANCIA_Q_REG(base, GANANCIA_Q_CTRL_OFS)) | ((v << GANANCIA_Q_CTRL_IRQ_EN_POS) & GANANCIA_Q_CTRL_IRQ_EN_MSK);
    GANANCIA_Q_REG(base, GANANCIA_Q_CTRL_OFS) = valor;
}

uint16_t ganancia_q_b_valor(uintptr_t base) {
    return (int16_t)(GANANCIA_Q_CAMPO(GANANCIA_Q_REG(base, GANANCIA_Q_B_OFS), GANANCIA_Q_B_VALOR_POS));
}

void ganancia_q_pon_b_valor(uintptr_t base, uint32_t v) {
    uint32_t valor = ((v << GANANCIA_Q_B_VALOR_POS) & GANANCIA_Q_B_VALOR_MSK) | (GANANCIA_Q_REG(base, GANANCIA_Q_B_OFS));
    GANANCIA_Q_REG(base, GANANCIA_Q_B_OFS) = valor;
}

uint32_t ganancia_q_estado_desb(uintptr_t base) {
    return GANANCIA_Q_CAMPO(GANANCIA_Q_REG(base, GANANCIA_Q_ESTADO_OFS), GANANCIA_Q_ESTADO_DESB_POS);
}

void ganancia_q_borra_estado_desb(uintptr_t base) {
    uint32_t valor = (GANANCIA_Q_REG(base, GANANCIA_Q_ESTADO_OFS)) & ~GANANCIA_Q_ESTADO_DESB_MSK;
    GANANCIA_Q_REG(base, GANANCIA_Q_ESTADO_OFS) = valor | GANANCIA_Q_ESTADO_DESB_MSK;
}

int main(int argc, char **argv) {
    if (argc != 2) {
        printf("Error: falta la base del periférico en hexadecimal\n");
        return 1;
    }

    uintptr_t base = strtoul(argv[1], NULL, 16);

    int comprueba = ganancia_q_comprueba(base);
    if (comprueba == -1) {
        printf("No hay un ganancia_q de esta versión\n");
        return 1;
    }

    uint32_t modo = ganancia_q_ctrl_modo(base);
    ganancia_q_pon_ctrl_modo(base, modo | 0x01);

    uint32_t sat = ganancia_q_ctrl_sat(base);
    ganancia_q_pon_ctrl_sat(base, sat | 0x04);

    uint16_t b = ganancia_q_b_valor(base);
    ganancia_q_pon_b_valor(base, (uint16_t)b * 2);

    ganancia_q_pon_ctrl_irq_en(base, 1);

    // Ráfaga de muestras enviada por el DMA

    uint32_t estado = GANANCIA_Q_REG(base, GANANCIA_Q_ESTADO_OFS);
    printf("Estado: 0x%08x\n", estado);
    if (estado & GANANCIA_Q_ESTADO_DESB_MSK) {
        ganancia_q_borra_estado_desb(base);
        printf("Se ha borrado el bit de desborde\n");
    }

    return 0;
}
