#include "ganancia_q.h"
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

int main(int argc, char **argv) {
    if (argc != 2) {
        fprintf(stderr, "Uso: %s <base>\n", argv[0]);
        return 1;
    }

    uintptr_t base = strtoul(argv[1], NULL, 16);
    if (ganancia_q_comprueba(base) == -1) {
        fprintf(stderr, "No hay un ganancia_q de esta versión en la base %08lx\n", base);
        return 1;
    }

    uint32_t ctrl_modo = ganancia_q_ctrl_modo(base);
    if ((ctrl_modo & GANANCIA_Q_CTRL_MODO_MSK) != GANANCIA_Q_CTRL_MODO_POS) {
        fprintf(stderr, "El modo de redondeo no está configurado correctamente\n");
        return 1;
    }

    uint32_t ctrl_sat = ganancia_q_ctrl_sat(base);
    if ((ctrl_sat & (GANANCIA_Q_CTRL_SAT_MSK ^ GANANCIA_Q_CTRL_SAT_POS)) != 0) {
        fprintf(stderr, "La saturación no está configurada correctamente\n");
        return 1;
    }

    uint32_t b_valor = ganancia_q_b_valor(base);
    if (b_valor != 0x00007FFF) {
        fprintf(stderr, "La ganancia no está configurada correctamente\n");
        return 1;
    }

    uint32_t ctrl_irq_en = ganancia_q_ctrl_irq_en(base);
    if ((ctrl_irq_en & GANANCIA_Q_CTRL_IRQ_EN_MSK) == 0) {
        fprintf(stderr, "La interrupción de desborde no está habilitada\n");
        return 1;
    }

    // Esperar a que el DMA haya enviado la ráfaga de muestras
    usleep(100000);

    uint32_t estado = ganancia_q_estado_ocupacion(base);
    if (ganancia_q_estado_desb(base) == 0) {
        fprintf(stderr, "No hay un desborde\n");
    }
    // Eliminé la llamada a ganancia_q_borra_estado_desb para evitar el uso de una variable no utilizada
    return 0;
}
