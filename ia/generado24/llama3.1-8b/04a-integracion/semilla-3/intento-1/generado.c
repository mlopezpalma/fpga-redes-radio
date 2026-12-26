#include "ganancia_q.h"

int main(int argc, char **argv) {
    if (argc != 2) {
        printf("Uso: %s <base>\n", argv[0]);
        return 1;
    }

    uintptr_t base = strtoul(argv[1], NULL, 16);
    if (ganancia_q_comprueba(base) == -1) {
        printf("No hay un ganancia_q de esta versión en la base %08x\n", base);
        return 1;
    }

    uint32_t ctrl_modo = ganancia_q_ctrl_modo(base);
    if ((ctrl_modo & GANANCIA_Q_CTRL_MODO_MSK) != GANANCIA_Q_CTRL_MODO_POS) {
        printf("El modo de redondeo no está configurado correctamente\n");
        return 1;
    }

    uint32_t ctrl_sat = ganancia_q_ctrl_sat(base);
    if ((ctrl_sat & GANANCIA_Q_CTRL_SAT_MSK) != GANANCIA_Q_CTRL_SAT_POS) {
        printf("La saturación no está configurada correctamente\n");
        return 1;
    }

    uint32_t b_valor = ganancia_q_b_valor(base);
    if (b_valor != 0x00007FFF) {
        printf("La ganancia no está configurada correctamente\n");
        return 1;
    }

    uint32_t ctrl_irq_en = ganancia_q_ctrl_irq_en(base);
    if ((ctrl_irq_en & GANANCIA_Q_CTRL_IRQ_EN_MSK) == 0) {
        printf("La interrupción de desborde no está habilitada\n");
        return 1;
    }

    // Esperar a que el DMA haya enviado la ráfaga de muestras
    sleep(1);

    uint32_t estado = ganancia_q_estado_ocupacion(base);
    if (ganancia_q_estado_desb(base) == 0) {
        printf("No hay un desborde\n");
    }
    ganancia_q_borra_estado_desb(base);

    return 0;
}
