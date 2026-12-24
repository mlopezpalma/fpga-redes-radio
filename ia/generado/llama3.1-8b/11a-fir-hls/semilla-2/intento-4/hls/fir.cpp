#include <ap_int.h>
#include "fir_coef.h"

typedef ap_int<16> dato_t;
typedef ap_int<15> coef_t;

void fir(hls::stream<dato_t> &x, hls::stream<dato_t> &y) {
  static ap_int<36> acc = 0;
  const int N = 16; // tomas
  const coef_t COEF[N] = {-42, -177, -406, -352, 669, 2961, 5846, 7885,
                         7885, 5846, 2961, 669, -352, -406, -177, -42};
  for (int i = 0; i < N; ++i) {
    if (!x.empty()) {
      // Línea de retardo a cero
      acc -= COEF[i] * x.read();
      x.pop();
    }
    y << (acc + (1 << 14) >> 15);
  }
}
