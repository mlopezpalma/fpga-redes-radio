#include <ap_fixed.h>
#include <ap_axi_sdata.h>

#define N 16

typedef ap_int<16> dato_t;
typedef ap_fixed<36, 20> acc_t; // Acumulador de 36 bits con 20 bits fraccionarios

static const acc_t COEF[N] = {
    -42, -177, -406, -352, 669, 2961, 5846, 7885,
    7885, 5846, 2961, 669, -352, -406, -177, -42,
};

void fir(hls::stream<ap_axi_sdata<16, 0, 0, 0, 0>> &x, hls::stream<ap_axi_sdata<16, 0, 0, 0, 0>> &y) {
    static acc_t linea[N];
    int i = 0;

    #pragma HLS INTERFACE axis port=x
    #pragma HLS INTERFACE axis port=y
    #pragma HLS INTERFACE s_axilite port=i bundle=CTRL
    #pragma HLS INTERFACE ap_ctrl_none port=return

    #pragma HLS PIPELINE II=1 style=flp

    while (i < N) {
        dato_t x_data = x.read();
        linea[i] = x_data;
        i++;
    }

    for (; i < 2 * N; i++) {
        dato_t x_data = x.read();
        linea[i % N] = x_data;
    }

    for (int j = 0; j < N; j++) {
        acc_t acc = 0;
        for (int k = 0; k < N; k++) {
            acc += COEF[k] * linea[(j + k) % N];
        }
        int y_data = round(acc / (1 << 15));
        ap_axi_sdata<16, 0, 0, 0, 0> y_data_axi;
        y_data_axi.data = y_data;
        y.write(y_data_axi);
    }
}
