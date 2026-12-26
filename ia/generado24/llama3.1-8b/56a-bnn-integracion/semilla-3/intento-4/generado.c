#include <stdint.h>
#include <unistd.h>
#include <stdio.h>

// Macros definidos en la cabecera ip/sw/bnn.h
#define BNN_TAMANO 0x20u
#define BNN_ID 0x56A00100u

// Función para comprobar si el periférico está presente
int bnn_comprueba(uintptr_t base) {
    uint32_t id = BNN_REG(base, BNN_ID_OFS);
    return (id == BNN_ID_RESET) ? 0 : -1;
}

// Función para obtener la forma de la red
uint32_t bnn_forma_n0(uintptr_t base) {
    return BNN_CAMPO(BNN_REG(base, BNN_FORMA_OFS), BNN_FORMA_N0_POS);
}

uint32_t bnn_forma_n1(uintptr_t base) {
    return BNN_CAMPO(BNN_REG(base, BNN_FORMA_OFS), BNN_FORMA_N1_POS);
}

uint32_t bnn_forma_n2(uintptr_t base) {
    return BNN_CAMPO(BNN_REG(base, BNN_FORMA_OFS), BNN_FORMA_N2_POS);
}

// Función para obtener el estado de la red
uint32_t bnn_estado_res(uintptr_t base) {
    return BNN_CAMPO(BNN_REG(base, BNN_ESTADO_OFS), BNN_ESTADO_RES_POS);
}

void bnn_borra_estado_res(uintptr_t base) {
    uint32_t reg = BNN_REG(base, BNN_ESTADO_OFS);
    reg |= (1 << BNN_ESTADO_RES_POS); // Corregido aquí
    BNN_REG(base, BNN_ESTADO_OFS) = reg;
}

uint32_t bnn_estado_desb(uintptr_t base) {
    return BNN_CAMPO(BNN_REG(base, BNN_ESTADO_OFS), BNN_ESTADO_DESB_POS);
}

void bnn_borra_estado_desb(uintptr_t base) {
    uint32_t reg = BNN_REG(base, BNN_ESTADO_OFS);
    reg |= (1 << BNN_ESTADO_DESB_POS); // Corregido aquí
    BNN_REG(base, BNN_ESTADO_OFS) = reg;
}

// Función para obtener la ocupación de resultados
uint32_t bnn_ocupacion_valor(uintptr_t base) {
    return BNN_CAMPO(BNN_REG(base, BNN_OCUPACION_OFS), BNN_OCUPACION_VALOR_POS);
}

// Función para esperar a que el periférico esté listo
int bnn_espera(uintptr_t base, unsigned ms) {
    uint32_t estado;
    while (ms--) {
        usleep(1000); // espera 1 milisegundo
        estado = bnn_estado_res(base);
        if (estado == BNN_ESTADO_RES_MSK)
            return bnn_ocupacion_valor(base);
        else if ((estado & BNN_ESTADO_DESB_MSK) != 0) // Corregido aquí
            return -2;
    }
    return -1; // tiempo agotado
}

// Función para imprimir la forma de la red
void imprime_forma(uintptr_t base) {
    uint32_t n0, n1, n2;
    n0 = bnn_forma_n0(base);
    n1 = bnn_forma_n1(base);
    n2 = bnn_forma_n2(base);
    printf("FORMA: N0=%u, N1=0x%04X, N2=0x%08X\n", n0, n1, n2);
}

int main() {
    uintptr_t base;
    // Simulación del mapa con un vector
    uint32_t data[] = { /* datos simulados */ };
    base = (uintptr_t)data;

    int resultado;
    resultado = bnn_comprueba(base);
    if (resultado == 0) {
        printf("Periférico presente\n");
        imprime_forma(base);
        resultado = bnn_espera(base, 100); // espera 100 milisegundos
        printf("Resultado: %d\n", resultado);
    } else {
        printf("Periférico no encontrado\n");
    }

    return 0;
}
