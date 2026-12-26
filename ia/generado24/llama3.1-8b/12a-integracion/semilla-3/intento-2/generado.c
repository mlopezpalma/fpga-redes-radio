#include <stdio.h>
#include <stdint.h>
#include "carga.h"
#include <string.h> // incluye la cabecera para strcmp
#include <unistd.h> // incluye la cabecera para usleep
#include <stdlib.h> // incluye la cabecera para strtoul

#define BASE 0x10000000 // dirección del periférico (reemplaza con la tuya)

int main(int argc, char **argv) {
    uintptr_t base = BASE;
    uint32_t valor;

    if (argc > 1 && strcmp(argv[1], "-s") == 0) {
        carga_pon_ctrl_en(base, 1);
        while (!carga_estado_fin(base)) {
            usleep(10000); // espera un poco antes de seguir
        }
        printf("Estado final: %08x\n", carga_estado_fin(base));
    } else if (argc > 2 && strcmp(argv[2], "-s") == 0) { // comprobación de la opción -s en el segundo argumento
        carga_pon_ctrl_en(base, 1);
        while (!carga_estado_fin(base)) {
            usleep(10000); // espera un poco antes de seguir
        }
        printf("Estado final: %08x\n", carga_estado_fin(base));
    } else {
        if (carga_comprueba(base) == -1) {
            printf("No se encontró una carga en la base proporcionada.\n");
            return 1;
        }

        // Habilita interrupción
        carga_pon_ctrl_irq_en(base, 1);

        // Arranca la carga
        carga_pon_ctrl_en(base, 1);

        // Espera la interrupción con UIO (read() bloqueante sobre /dev/uio0)
        FILE *f = fopen("/dev/uio0", "r");
        if (!f) {
            perror("Error al abrir el fichero uio0");
            return 1;
        }
        uint32_t valor = fread(NULL, 1, sizeof(uint32_t), f);
        fclose(f);

        // Lee FIRMA
        valor = carga_firma_valor(base);

        // Compara FIRMA con la esperada (argumento en hexadecimal)
        if (argc > 3) {
            uint32_t valor_esperado = strtoul(argv[3], NULL, 16);
            if (valor != valor_esperado) {
                printf("FIRMA no coincide: %08x vs %08x\n", valor, valor_esperado);
                return 1;
            }
        }

        // Borra FIN
        carga_borra_estado_fin(base);

        printf("Carga exitosa.\n");
    }

    return 0;
}
