#include "carga.h"
#include <stdio.h>
#include <string.h>
#include <fcntl.h>
#include <sys/types.h>
#include <unistd.h>

int main(int argc, char **argv) {
    uintptr_t base = 0x12a00000; // dirección del periférico

    if (argc > 1 && strcmp(argv[1], "-s") == 0) {
        printf("Sondeando estado...\n");
        uint32_t fin = carga_estado_fin(base);
        if ((fin & CARGA_ESTADO_FIN_MSK) != 0) {
            printf("Estado final: %x\n", fin);
            return -1;
        }
    }

    // Comprobamos el ID
    int id = carga_comprueba(base);
    if (id == -1) {
        printf("No se encontró un carga de esta versión.\n");
        return 1;
    } else if (id != CARGA_ID) {
        printf("ID no válido: %x\n", id);
        return 2;
    }

    // Habilitamos la interrupción
    uint32_t ctrl = carga_ctrl_en(base);
    if ((ctrl & CARGA_CTRL_IRQ_EN_MSK) == 0) {
        printf("Interrupción no habilitada.\n");
        return 3;
    }
    carga_pon_ctrl_irq_en(base, 1);

    // Arrancamos la carga
    ctrl = carga_ctrl_en(base);
    if ((ctrl & CARGA_CTRL_EN_MSK) != 0) {
        printf("Carga ya arrancada.\n");
        return 4;
    }
    carga_pon_ctrl_en(base, 1);

    // Esperamos la interrupción con UIO
    int fd = open("/dev/uio0", O_RDONLY);
    if (fd < 0) {
        perror("Error al abrir /dev/uio0.");
        return 5;
    }
    char buffer[1024];
    ssize_t bytes_leidos = read(fd, buffer, sizeof(buffer));
    if (bytes_leidos <= 0) {
        perror("Error al leer de /dev/uio0.");
        close(fd);
        return 6;
    }
    write(fd, "1", 1); // rearmamos la interrupción

    // Leemos la firma
    uint32_t firma = carga_firma_valor(base);

    // Comparamos la firma con la esperada
    if (argc > 2 && strcmp(argv[2], argv[3]) == 0) {
        printf("Firma correcta: %x\n", firma);
        return 0;
    } else {
        printf("Firma incorrecta: %x\n", firma);
        return 7;
    }

    close(fd);
    return 8; // no debería llegar aquí
}
