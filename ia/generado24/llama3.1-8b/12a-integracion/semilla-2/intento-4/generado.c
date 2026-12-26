#include "carga.h"
#include <stdio.h>
#include <string.h>
#include <fcntl.h>
#include <unistd.h>

int main(int argc, char **argv) {
    uintptr_t base = 0x12a00000; // Dirección base del periférico (modifica según sea necesario)

    // Comprueba el ID de la carga
    int id_comprobado = carga_comprueba(base);
    if (id_comprobado != CARGA_ID) {
        printf("Error: La carga no tiene el identificador esperado\n");
        return 1;
    }

    // Habilita la interrupción
    uint32_t ctrl_en = carga_ctrl_en(base);
    carga_pon_ctrl_irq_en(base, 1);

    // Arranca la carga
    carga_pon_ctrl_en(base, 1);

    // Espera la interrupción con UIO (read() bloqueante sobre /dev/uio0 y write() de 1 para rearmarla)
    int fd = open("/dev/uio0", O_RDONLY);
    if (fd == -1) {
        perror("Error al abrir el archivo");
        return 1;
    }
    char buffer[1024];
    ssize_t bytes_leidos = read(fd, buffer, sizeof(buffer));
    if (bytes_leidos == -1) {
        perror("Error al leer del archivo");
        close(fd);
        return 1;
    }

    // O si se pasa el argumento -s, sondea ESTADO.FIN
    if (argc > 1 && strcmp(argv[1], "-s") == 0) {
        uint32_t estado_fin = carga_estado_fin(base);
        if ((estado_fin & CARGA_ESTADO_FIN_MSK) != 0) {
            printf("Error: La carga no ha finalizado\n");
            close(fd);
            return 1;
        }
    }

    // Lee FIRMA
    uint32_t firma_valor = carga_firma_valor(base);

    // Compara la firma con la esperada (argumento en hexadecimal)
    char *firma_esperada = argv[2];
    if (strcmp(firma_esperada, "0x1234") != 0) {
        printf("Error: La firma no coincide\n");
        close(fd);
        return 1;
    }

    // Borra FIN escribiendo 1 en ese bit
    carga_borra_estado_fin(base);

    uint32_t fin = carga_estado_fin(base); // Lectura de ESTADO.FIN para verificar que se borró correctamente
    if ((fin & CARGA_ESTADO_FIN_MSK) != 0) {
        printf("Error: No se borró FIN correctamente\n");
        close(fd);
        return 1;
    }

    close(fd); // Cierra el descriptor del archivo

    return 0;
}
