#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <fcntl.h>
#include "carga.h"

int main(int argc, char *argv[]) {
    uintptr_t base = (uintptr_t)0x1000; // Base del periférico, ajustar según sea necesario
    uint32_t firma_esperada;
    int fd;

    if (argc < 2 || strcmp(argv[1], "-s") != 0) {
        printf("Comprueba la carga con ID 12A y firma especificada.\n");
        if (carga_comprueba(base)) {
            printf("La carga está presente y es correcta.\n");
        } else {
            printf("No se encontró una carga compatible o la versión no coincide.\n");
            return -1;
        }
    }

    // Habilitar interrupción
    carga_pon_ctrl_irq_en(base, 0x2);
    // Arrancar la carga
    carga_pon_ctrl_en(base, 0x1);

    if (argc > 2) {
        // Modo sondeo: esperar la interrupción o comprobar el estado
        fd = open("/dev/uio0", O_RDONLY);
        while (1) {
            char buffer[4];
            ssize_t result = read(fd, buffer, sizeof(buffer));
            if (result < 0 || strcmp(buffer, "stop\n") == 0) {
                break;
            }
        }
        close(fd);

        // Rearmar la interrupción
        write(1, "1", 1);
    } else {
        // Modo de comprobación: leer y comparar la firma
        firma_esperada = strtoul(argv[2], NULL, 16);
        if (carga_firma_valor(base) == firma_esperada) {
            carga_borra_estado_fin(base); // Borrar el bit FIN
            return 0;
        } else {
            printf("La firma no coincide con la esperada.\n");
            return -2;
        }
    }

    return 0;
}
