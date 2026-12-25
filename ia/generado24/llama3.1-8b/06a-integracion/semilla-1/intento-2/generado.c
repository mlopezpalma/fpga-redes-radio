#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <sys/mman.h>
#include <time.h>

#define BARRIDO_TAMANO 0x10u
#define BARRIDO_ID 0x06A00100u

/* ID: Identificador: 06A, versión 1.0 */
#define BARRIDO_ID_OFS 0x00u
#define BARRIDO_ID_RESET 0x06A00100u

/* CTRL: Control */
#define BARRIDO_CTRL_OFS 0x04u
#define BARRIDO_CTRL_EN_POS 0u
#define BARRIDO_CTRL_EN_MSK 0x00000001u

/* ESTADO: Estado */
#define BARRIDO_ESTADO_OFS 0x08u
#define BARRIDO_ESTADO_LED_POS 0u
#define BARRIDO_ESTADO_LED_MSK 0x0000003Fu
#define BARRIDO_ESTADO_PAUSA_POS 8u
#define BARRIDO_ESTADO_PAUSA_MSK 0x00000100u

/* acceso: base es la dirección del periférico para el procesador */
#define BARRIDO_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define BARRIDO_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define BARRIDO_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

/* 0 si en base hay un barrido de esta versión; -1 si no */
int barrido_comprueba(uintptr_t base);

uint32_t barrido_ctrl_en(uintptr_t base);
void barrido_pon_ctrl_en(uintptr_t base, uint32_t v);
uint32_t barrido_estado_led(uintptr_t base);
uint32_t barrido_estado_pausa(uintptr_t base);

int main(int argc, char **argv) {
    if (argc != 2) {
        fprintf(stderr, "Uso: %s <base>\n", argv[0]);
        return EXIT_FAILURE;
    }

    uintptr_t base = strtoul(argv[1], NULL, 16);
    if (!base) {
        perror("strtoul");
        return EXIT_FAILURE;
    }

    int id = barrido_comprueba(base);
    if (id != BARRIDO_ID) {
        printf("No es un barrido de versión %04X\n", BARRIDO_ID);
        return EXIT_SUCCESS;
    }

    uint32_t ctrl_en = barrido_ctrl_en(base);
    if (ctrl_en == 1) {
        printf("Barrido ya iniciado. Poniendo CTRL.EN a 0.\n");
        barrido_pon_ctrl_en(base, 0);
    } else {
        printf("Poniendo CTRL.EN a 1.\n");
        barrido_pon_ctrl_en(base, 1);

        struct timespec ts;
        while (ts.tv_sec < 10) {
            uint32_t estado_led = barrido_estado_led(base);
            uint32_t estado_pausa = barrido_estado_pausa(base);

            printf("Estado LED: ");
            for (int i = 3; i >= 0; --i) {
                printf("%d", (estado_led >> i) & 1);
            }
            printf("\n");
            if (estado_pausa)
                printf("PAUSA\n");

            clock_gettime(CLOCK_REALTIME, &ts);
            ts.tv_nsec += 100 * 1000000;
            while (ts.tv_nsec >= 1000000000) {
                ts.tv_sec++;
                ts.tv_nsec -= 1000000000;
            }
        }

        barrido_pon_ctrl_en(base, 0);
    }

    return EXIT_SUCCESS;
}
