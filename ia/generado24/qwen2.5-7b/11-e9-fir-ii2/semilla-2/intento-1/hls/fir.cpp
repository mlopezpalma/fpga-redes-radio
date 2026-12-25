#include <ap_int.h>
#include <algorithm>

using namespace ap_axi_stream;

const int N = 16;
const int FRAC = 15;
const int ACCUM_BITS = 36;
const int OUT_BITS = 16;

static const signed short COEF[N] = {
    -42, -177, -406, -352, 669, 2961, 5846, 7885,
    7885, 5846, 2961, 669, -352, -406, -177, -42
};

struct fir_struct {
    ap_axis<signed short, N, ACCUM_BITS, OUT_BITS> x;
    ap_axis<signed short, N, ACCUM_BITS, OUT_BITS> y;
};

void fir(fir_struct &fir_inout) {
#pragma HLS INTERFACE axis port=x
#pragma HLS INTERFACE axis port=y
#pragma HLS INTERFACE ap_ctrl_none port=return

#pragma HLS DATAFLOW

    ap_axiu<signed short, 0, 0, 0> x_data;
    ap_axiu<signed short, 0, 0, 0> y_data;
    signed short linea[N];
    signed int accu;

    fir_inout.x.read(x_data);
    for (int i = 0; i < N; ++i) {
        linea[i] = x_data.data;
    }

    for (int j = 0; j < N; ++j) {
#pragma HLS PIPELINE II=2
        accu = 0;
        for (int i = 0; i < N; ++i) {
            int prod = static_cast<int>(linea[i]) * COEF[j - i];
            if (prod > (1 << (FRAC + ACCUM_BITS - 1)) - 1) {
                prod = (1 << FRAC + ACCUM_BITS - 1) - 1;
            } else if (prod < -(1 << (FRAC + ACCUM_BITS - 1))) {
                prod = -(1 << FRAC + ACCUM_BITS - 1);
            }
            accu += prod >> 15;
        }
        y_data.data = static_cast<signed short>((accu + (1 << (FRAC - 1))) >> FRAC);
        fir_inout.y.write(y_data);
    }
}
