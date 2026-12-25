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

// Definición de la función bnn_comprueba
int bnn_comprueba(uintptr_t base) {
    int resultado = -1;
    if (BNN_ID == BNN_REG(base, BNN_ID_OFS)) {
        resultado = 0;
    }
    return resultado;
}

// Definición de las funciones para leer campos del registro
uint32_t bnn_forma_n0(uintptr_t base) {
    uint32_t forma_n0 = (BNN_REG(base, BNN_FORMA_OFS) >> BNN_FORMA_N0_POS) & BNN_FORMA_N0_MSK;
    return forma_n0;
}

uint32_t bnn_forma_n1(uintptr_t base) {
    uint32_t forma_n1 = ((BNN_REG(base, BNN_FORMA_OFS) >> BNN_FORMA_N1_POS) & BNN_FORMA_N1_MSK);
    return forma_n1;
}

uint32_t bnn_forma_n2(uintptr_t base) {
    uint32_t forma_n2 = ((BNN_REG(base, BNN_FORMA_OFS) >> BNN_FORMA_N2_POS) & BNN_FORMA_N2_MSK);
    return forma_n2;
}

// Definición de las funciones para leer campos del registro
uint32_t bnn_estado_res(uintptr_t base) {
    uint32_t estado_res = (BNN_REG(base, BNN_ESTADO_OFS) >> BNN_ESTADO_RES_POS) & BNN_ESTADO_RES_MSK;
    return estado_res;
}

void bnn_borra_estado_res(uintptr_t base) {
    uint32_t estado = (BNN_REG(base, BNN_ESTADO_OFS)) | BNN_PON(BNN_ESTADO_RES, 1);
    BNN_REG(base, BNN_ESTADO_OFS) = estado;
}

uint32_t bnn_estado_desb(uintptr_t base) {
    uint32_t estado_desb = (BNN_REG(base, BNN_ESTADO_OFS) >> BNN_ESTADO_DESB_POS) & BNN_ESTADO_DESB_MSK;
    return estado_desb;
}

void bnn_borra_estado_desb(uintptr_t base) {
    uint32_t estado = (BNN_REG(base, BNN_ESTADO_OFS)) | BNN_PON(BNN_ESTADO_DESB, 1);
    BNN_REG(base, BNN_ESTADO_OFS) = estado;
}

uint32_t bnn_ocupacion_valor(uintptr_t base) {
    uint32_t ocupacion_valor = (BNN_REG(base, BNN_OCUPACION_OFS)) & BNN_OCUPACION_VALOR_MSK;
    return ocupacion_valor;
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
