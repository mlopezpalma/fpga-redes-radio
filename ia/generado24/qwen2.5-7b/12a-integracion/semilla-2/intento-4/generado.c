#include <stdio.h>
#include <stdlib.h>
#include <fcntl.h>
#include <unistd.h>
#include <string.h>
#include <errno.h>

#include "carga.h"

int main(int argc, char *argv[]) {
    uintptr_t base = (uintptr_t)0x1000; // Dirección del periférico en memoria
    int fd;
    uint32_t esperada;

    if (argc > 1 && strcmp(argv[1], "-s") == 0) {
        printf("Sondeando estado...\n");
        esperada = CARGA_FIRMA_VALOR_MSK; // Puedes cambiar esto por el valor real que esperas
        while (CARGA_ESTADO_FIN(base) == 0) {
            usleep(1000); // Espera un microsegundo
        }
    } else {
        if (carga_comprueba(base) != CARGA_ID_RESET) {
            printf("No es una carga de 12a\n");
            return -1;
        }

        printf("Habilitando interrupción...\n");
        carga_pon_ctrl_irq_en(base, CARGA_CTRL_IRQ_EN_MSK);
        
        printf("Arrancando la carga...\n");
        carga_pon_ctrl_en(base, CARGA_CTRL_EN_MSK);

        fd = open("/dev/uio0", O_RDONLY);
        if (fd < 0) {
            perror("open /dev/uio0");
            return -1;
        }

        printf("Esperando interrupción...\n");
        while (read(fd, &esperada, sizeof(uint32_t)) == -1 && errno != EINTR) {
            continue;
        }
        close(fd);

        if (argc > 1 && strcmp(argv[1], "-r") == 0) {
            printf("Rearmando UIO...\n");
            write(fd, "1", 1);
        }

        esperada = strtoul(argv[2], NULL, 16); // Convertir argumento hexadecimal a entero
        if (CARGA_FIRMA_VALOR(base) == esperada) {
            printf("Firma coincide\n");
            carga_borra_estado_fin(base);
            return 0;
        } else {
            printf("Firma no coincide. Esperada: %x, obtenida: %x\n", esperada, CARGA_FIRMA_VALOR(base));
            return -1;
        }
    }

    return 0;
}
