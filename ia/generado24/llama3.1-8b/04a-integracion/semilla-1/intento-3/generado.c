#include <stdio.h>
#include <stdint.h>
#include <sys/mman.h>
#include <fcntl.h>

#define GANANCIA_Q_ID_OFS 0x00u
#define GANANCIA_Q_CTRL_MODO_MSK 0x00000003u
#define GANANCIA_Q_CTRL_SAT_MSK 0x00000004u
#define GANANCIA_Q_CTRL_IRQ_EN_MSK 0x00000008u
#define GANANCIA_Q_B_VALOR_MSK 0x0000FFFFu
#define GANANCIA_Q_ESTADO_DESB_POS 0u
#define GANANCIA_Q_ESTADO_OCUPACION_POS 8u

int ganancia_q_comprueba(uintptr_t base);
uint32_t ganancia_q_reg(uint8_t ofs);
void ganancia_q_pon_ctrl_modo(uintptr_t base, uint32_t v);
uint32_t ganancia_q_ctrl_sat(uintptr_t base);
void ganancia_q_pon_ctrl_sat(uintptr_t base, uint32_t v);
uint32_t ganancia_q_ctrl_irq_en(uintptr_t base);
void ganancia_q_pon_ctrl_irq_en(uintptr_t base, uint32_t v);
uint32_t ganancia_q_b_valor(uintptr_t base);
void ganancia_q_pon_b_valor(uintptr_t base, uint32_t v);
uint32_t ganancia_q_estado_desb(uintptr_t base);
void ganancia_q_borra_estado_desb(uintptr_t base);

int main(int argc, char **argv) {
    if (argc != 2) {
        fprintf(stderr, "Uso: %s <base>\n", argv[0]);
        return 1;
    }

    uintptr_t base = strtoul(argv[1], NULL, 16);
    uint32_t id = ganancia_q_reg(GANANCIA_Q_ID_OFS);

    if (id != GANANCIA_Q_ID_RESET) {
        fprintf(stderr, "Registro ID no es el esperado: %08x\n", id);
        return 1;
    }

    // Comprobar registro ID
    int id_comprobado = ganancia_q_comprueba(base);

    if (!id_comprobado) {
        fprintf(stderr, "No se encontró un ganancia_q de la versión 04a\n");
        return 1;
    }

    // Poner modo de redondeo al par
    uint32_t ctrl_modo = ganancia_q_ctrl_modo(base);
    ctrl_modo |= (1u << GANANCIA_Q_CTRL_MODO_POS);
    ganancia_q_pon_ctrl_modo(base, ctrl_modo);

    // Poner saturación en CTRL
    uint32_t ctrl_sat = ganancia_q_ctrl_sat(base);
    ctrl_sat |= (1u << GANANCIA_Q_CTRL_SAT_POS);
    ganancia_q_pon_ctrl_sat(base, ctrl_sat);

    // Habilitar interrupción de desborde
    uint32_t ctrl_irq_en = ganancia_q_ctrl_irq_en(base);
    ctrl_irq_en |= (1u << GANANCIA_Q_CTRL_IRQ_EN_POS);
    ganancia_q_pon_ctrl_irq_en(base, ctrl_irq_en);

    // Poner ganancia a 0.5 en B (Q1.15)
    uint32_t b_valor = ((0x7FFFu) << GANANCIA_Q_B_VALOR_POS);
    ganancia_q_pon_b_valor(base, b_valor);

    // Esperar a que se complete la ráfaga de muestras enviada por el DMA
    usleep(100000); // tiempo suficiente para que se completen las operaciones

    // Leer ESTADO
    uint32_t estado = ganancia_q_estado_desb(base);

    // Informar si DESB vale 1 y borrarlo escribiendo 1 solo en ese bit
    if (estado & (1u << GANANCIA_Q_ESTADO_DESB_POS)) {
        printf("DESBOURDE: %d\n", ganancia_q_estado_ocupacion(base));
        ganancia_q_borra_estado_desb(base);
    }

    return 0;
}
