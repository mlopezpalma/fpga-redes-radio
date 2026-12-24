#include <ap_int.h>
#include "fir_coef.h"

void fir(hls::stream<ap_int<16>> &x, hls::stream<ap_int<16>> &y) {
  static ap_int<36> acc = 0;
  for (int i = 0; i < N; ++i) {
    if (!x.empty()) {
      // Línea de retardo a cero
      acc -= COEF[i] * x.read();
      x.pop();
    }
    // Pipeline II=1
    #pragma HLS pipeline II=1
    y << (acc + (1 << 14) >> 15);
  }
}
