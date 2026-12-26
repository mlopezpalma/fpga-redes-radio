#include <stdint.h>
#include <unistd.h>
#include "ip/sw/bnn.h"

#define BNN_TAMANO 0x20u
#define BNN_ID 0x56A00100u

/* ID: Identificador: 56A, versión 1.0 */
#define BNN_ID_OFS 0x00u
#define BNN_ID_RESET 0x56A00100u

/* FORMA: Forma de la red */
#define BNN_FORMA_OFS 0x04u
#define BNN_FORMA_RESET 0x0A800310u
#define BNN_FORMA_N0_POS 0u
#define BNN_FORMA_N0_MSK 0x0000FFFFu
#define BNN_FORMA_N1_POS 16u
#define BNN_FORMA_N1_MSK 0x00FF0000u
#define BNN_FORMA_N2_POS 24u
#define BNN_FORMA_N2_MSK 0xFF000000u

/* CTRL: Control */
#define BNN_CTRL_OFS 0x08u
#define BNN_CTRL_IRQ_EN_POS 0u
#define BNN_CTRL_IRQ_EN_MSK 0x00000001u

/* ESTADO: Estado; los w1c se borran escribiendo 1 */
#define BNN_ESTADO_OFS 0x0Cu
#define BNN_ESTADO_RES_POS 0u
#define BNN_ESTADO_RES_MSK 0x00000001u
#define BNN_ESTADO_DESB_POS 1u
#define BNN_ESTADO_DESB_MSK 0x00000002u
#define BNN_ESTADO_LISTO_POS 2u
#define BNN_ESTADO_LISTO_MSK 0x00000004u

/* OCUPACION: Resultados en el FIFO de salida */
#define BNN_OCUPACION_OFS 0x10u
#define BNN_OCUPACION_VALOR_POS 0u
#define BNN_OCUPACION_VALOR_MSK 0x00000007u

#define BNN_REG(base, ofs) \
    (*(volatile uint32_t *)((uintptr_t)(base) + (ofs)))
#define BNN_CAMPO(v, c) (((v) & c##_MSK) >> c##_POS)
#define BNN_PON(c, x) (((uint32_t)(x) << c##_POS) & c##_MSK)

int bnn_comprueba(uintptr_t base) {
    uint32_t id = BNN_REG(base, BNN_ID_OFS);
    return (id == BNN_ID_RESET) ? 0 : -1;
}

void imprime_forma(uintptr_t base) {
    printf("FORMA: N0=%d, N1=0x%x, N2=0x%x\n",
           bnn_forma_n0(base),
           bnn_forma_n1(base),
           bnn_forma_n2(base));
}

int bnn_espera(uintptr_t base, unsigned ms) {
    int resultado = -1;
    while (ms-- > 0 && resultado == -1) {
        usleep(1000);
        resultado = bnn_estado_res(base);
        if (resultado != BNN_ESTADO_RES_MSK)
            break;
    }
    if (resultado == BNN_ESTADO_DESB_MSK) {
        bnn_borra_estado_desb(base);
        return -2;
    } else if (resultado == BNN_ESTADO_RES_MSK) {
        uint32_t ocupacion = bnn_ocupacion_valor(base);
        bnn_borra_estado_res(base);
        return ocupacion;
    }
    return resultado;
}

int main() {
    // Simula el mapa con un vector
    uintptr_t base = 0x10000000; // dirección del periférico

    if (bnn_comprueba(base) == -1)
        printf("No hay bnn en la dirección %p\n", (void*)base);
    else {
        imprime_forma(base);

        usleep(1000); // espera un segundo para que se active el estado RES

        int resultado = bnn_espera(base, 5000); // espera 5 segundos
        if (resultado == -1)
            printf("Se acabó el tiempo\n");
        else if (resultado == -2)
            printf("Error: DESB a 1\n");
        else
            printf("OCUPACION: %d\n", resultado);
    }

    return 0;
}
