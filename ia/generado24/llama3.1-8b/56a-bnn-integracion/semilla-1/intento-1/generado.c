#include <stdint.h>
#include <stdio.h>
#include <unistd.h>

// Definición de la función bnn_espera
int bnn_espera(uintptr_t base, unsigned ms) {
    int resultado = -1;
    while (ms > 0 && resultado == -1) {
        // Esperar un milisegundo y comprobar el estado del BNN
        usleep(1000);
        uint32_t estado_res = bnn_estado_res(base);
        if (estado_res != 0) {
            // Si se ha producido un error, devolver -2
            resultado = -2;
        } else if (bnn_estado_desb(base)) {
            // Si el desbarrancamiento está activado, limpiarlo y devolver la ocupación del FIFO de resultados
            bnn_borra_estado_desb(base);
            resultado = bnn_ocupacion_valor(base);
        }
    }
    return resultado;
}

// Definición de la función imprime_forma
void imprime_forma(uintptr_t base) {
    uint32_t forma_n0 = bnn_forma_n0(base);
    uint32_t forma_n1 = bnn_forma_n1(base);
    uint32_t forma_n2 = bnn_forma_n2(base);

    printf("FORMA (N0: 0x%08X, N1: 0x%08X, N2: 0x%08X)\n", forma_n0, forma_n1, forma_n2);
}

int main() {
    // Simulación del mapa de memoria
    uint8_t base_simulada[] = {0x00, 0x01, 0x02, /* ... */ };
    uintptr_t base = (uintptr_t)base_simulada;

    // Comprobar si el BNN está presente en la memoria
    int resultado = bnn_comprueba(base);
    if (resultado == -1) {
        printf("No se encontró un BNN de esta versión\n");
        return 1;
    }

    // Esperar a que se produzca un evento en el BNN
    resultado = bnn_espera(base, 10000); // Esperar durante 10 segundos

    if (resultado == -2) {
        printf("Error: desbarrancamiento activado\n");
    } else if (resultado > 0) {
        imprime_forma(base);
    }

    return 0;
}
