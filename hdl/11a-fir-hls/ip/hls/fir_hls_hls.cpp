// GENERADO por herramientas/ip.py desde ip.yaml: no editar a mano.
// La IP de Vitis HLS: fir() del diseño con s_axi_control (ap_ctrl_hs) y AXI4-Stream.
#include "fir.h"

void fir_hls_hls(hls::stream<dato_t> & x, hls::stream<dato_t> & y) {
#pragma HLS INTERFACE mode=axis port=x
#pragma HLS INTERFACE mode=axis port=y
#pragma HLS INTERFACE mode=s_axilite port=return bundle=control
    fir(x, y);
}
