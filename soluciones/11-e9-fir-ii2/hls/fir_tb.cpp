// Banco en C++ para csim y cosim: compara con las salidas del modelo (vectores.dat)
#include <cstdio>
#include "fir.h"

int main() {
    FILE *f = fopen("vectores.dat", "r");
    if (!f) { printf("falta vectores.dat\n"); return 2; }
    int n, x, yref, errores = 0;
    hls::stream<dato_t> sx, sy;
    if (fscanf(f, "%d", &n) != 1) return 2;
    for (int i = 0; i < n; i++) {
        if (fscanf(f, "%d %d", &x, &yref) != 2) return 2;
        sx.write(x);
        fir(sx, sy);
        int y = sy.read();
        errores += (y != yref);
    }
    fclose(f);
    printf("%d muestras, %d errores\n", n, errores);
    return errores != 0;
}
