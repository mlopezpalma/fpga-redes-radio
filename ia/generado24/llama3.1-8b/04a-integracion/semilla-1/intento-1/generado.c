#include <stdio.h>
#include <stdint.h>
#include <sys/mman.h>
#include <fcntl.h>

#include "ganancia_q.h"

int main(int argc, char **argv) {
    if (argc != 2) {
        fprintf(stderr, "Uso: %s <base>\n", argv[0]);
        return 1;
    }

    uintptr_t base = strtoul(argv[1], NULL, 16);

    if (!ganancia_q_comprueba(base)) {
        fprintf(stderr, "No se encontró un ganancia_q de la versión 04a\n");
        return 1;
    }

    // Comprobar registro ID
    uint32_t id = ganancia_q_reg(GANANCIA_Q_ID_OFS);
    if (id != GANANCIA_Q_ID_RESET) {
        fprintf(stderr, "Registro ID no es el esperado: %08x\n", id);
        return 1;
    }

    // Poner modo de redondeo al par
    ganancia_q_pon_ctrl_modo(GANANCIA_Q_CTRL_MODO_POS, GANANCIA_Q_CTRL_MODO_MSK | 1);

    // Poner saturación en CTRL
    ganancia_q_pon_ctrl_sat(GANANCIA_Q_CTRL_SAT_POS, GANANCIA_Q_CTRL_SAT_MSK | 1);

    // Habilitar interrupción de desborde
    ganancia_q_pon_ctrl_irq_en(GANANCIA_Q_CTRL_IRQ_EN_POS, GANANCIA_Q_CTRL_IRQ_EN_MSK | 1);

    // Poner ganancia a 0.5 en B (Q1.15)
    ganancia_q_pon_b_valor(GANANCIA_Q_B_VALOR_POS, 0x7FFFu);

    // Esperar a que se complete la ráfaga de muestras enviada por el DMA
    sleep(1); // tiempo suficiente para que se completen las operaciones

    // Leer ESTADO
    uint32_t estado = ganancia_q_estado(GANANCIA_Q_ESTADO_OFS);

    // Informar si DESB vale 1 y borrarlo escribiendo 1 solo en ese bit
    if (ganancia_q_campos(estado, GANANCIA_Q_ESTADO_DESB_POS) == 1u) {
        printf("DESBOURDE: %d\n", ganancia_q_campos(estado, GANANCIA_Q_ESTADO_OCUPACION_POS));
        ganancia_q_borra_estado_desb(GANANCIA_Q_ESTADO_OFS);
    }

    return 0;
}
