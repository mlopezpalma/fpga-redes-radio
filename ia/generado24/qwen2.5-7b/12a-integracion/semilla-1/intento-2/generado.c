#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <fcntl.h>
#include <unistd.h>
#include "carga.h"
#include <string.h> // Necesario para strcmp

int main(int argc, char *argv[]) {
    uintptr_t base = (uintptr_t)0x10000000; // Dirección base del periférico
    int fd;
    uint32_t expected_firma;

    if (argc > 1 && strcmp(argv[1], "-s") == 0) {
        printf("Sondeando estado...\n");
        if (carga_comprueba(base) != CARGA_ID_RESET) {
            fprintf(stderr, "No es una carga de ID correcto.\n");
            return -1;
        }
    } else {
        printf("Comprobando y arrancando carga...\n");

        // Comprobar la ID
        if (carga_comprueba(base) != CARGA_ID_RESET) {
            fprintf(stderr, "No es una carga de ID correcto.\n");
            return -1;
        }

        // Habilitar interrupción
        carga_pon_ctrl_irq_en(base, 1);

        // Arrancar la carga
        carga_pon_ctrl_en(base, 1);

        // Esperar la interrupción o sondear estado
        fd = open("/dev/uio0", O_RDONLY);
        if (fd == -1) {
            perror("open");
            return -1;
        }
        while (carga_estado_fin(base)) {
            if (read(fd, &expected_firma, sizeof(expected_firma)) != sizeof(expected_firma)) {
                perror("read");
                close(fd);
                return -1;
            }
            write(fd, "1", 1); // Reiniciar la interrupción
        }
        close(fd);

        // Leer y comparar la firma
        expected_firma = strtoul(argv[1], NULL, 16);
        if (expected_firma == carga_firma_valor(base)) {
            printf("Firma correcta.\n");
            return 0;
        } else {
            fprintf(stderr, "Firma incorrecta: esperada %x, obtenida %x\n", expected_firma, carga_firma_valor(base));
            return -1;
        }
    }

    // Borrar FIN y devolver
    carga_borra_estado_fin(base);
    return 0;
}
