// Codificador y decodificador de Hamming extendido SECDED: corrige un error y
// detecta dos. La palabra se indexa por su posición de Hamming: el bit p de pal
// es la posición p (0: paridad global; 1, 2, 4...: paridades; el resto, datos).
// Con K = 64 sale el (72, 64) de las memorias ECC. Registros a la entrada y a la
// salida: latencia de dos ciclos.
module secded #(
    parameter K = 64,                      // bits de dato
    // menor R con 2^R >= K + R + 1, y N = K + R + 1: se calculan, no se tocan
    parameter R = K <= 1 ? 2 : K <= 4 ? 3 : K <= 11 ? 4 : K <= 26 ? 5 :
                  K <= 57 ? 6 : K <= 120 ? 7 : K <= 247 ? 8 : 9,
    parameter N = K + R + 1
) (
    input  wire         clk,
    input  wire         rst,
    // codificador
    input  wire         cod_val,
    input  wire [K-1:0] dato,
    output reg  [N-1:0] pal,               // palabra codificada
    output reg          pal_val,
    // decodificador
    input  wire         dec_val,
    input  wire [N-1:0] recibida,
    output reg  [K-1:0] corregido,
    output reg  [R-1:0] sindrome,
    output reg          err_simple,         // un error, corregido
    output reg          err_doble,          // dos errores (o más): dato no fiable
    output reg          dec_val_sal
);
    function integer posicion(input integer i);       // posición del dato i
        integer p, n;
        begin
            n = -1;
            posicion = 0;
            for (p = 3; p < N; p = p + 1)
                if ((p & (p - 1)) != 0) begin
                    n = n + 1;
                    if (n == i) posicion = p;
                end
        end
    endfunction

    function [N-1:0] mascara(input integer j);       // posiciones con el bit j
        integer p;
        begin
            mascara = 0;
            for (p = 1; p < N; p = p + 1)
                mascara[p] = (p >> j) & 1;
        end
    endfunction

    // ---- registros de entrada
    reg [K-1:0] d_r;
    reg [N-1:0] r_r;
    reg         cv_r, dv_r;
    always @(posedge clk) begin
        d_r <= dato;
        r_r <= recibida;
        cv_r <= cod_val && !rst;
        dv_r <= dec_val && !rst;
    end

    // ---- codificador: coloca los datos y calcula las R paridades y la global
    wire [N-1:0] x;                          // datos en su sitio, paridades a 0
    wire [N-1:0] c;                          // con las paridades de Hamming
    genvar g;
    generate
        for (g = 0; g < N; g = g + 1) begin : vacia
            if (g == 0 || (g & (g - 1)) == 0) assign x[g] = 1'b0;
        end
        for (g = 0; g < K; g = g + 1) begin : coloca
            assign x[posicion(g)] = d_r[g];
        end
        for (g = 0; g < N; g = g + 1) begin : paridades
            if (g != 0 && (g & (g - 1)) == 0)
                assign c[g] = ^(x & mascara($clog2(g)));
            else if (g != 0)
                assign c[g] = x[g];
        end
    endgenerate
    assign c[0] = ^c[N-1:1];

    // ---- decodificador: síndrome, paridad global y corrección
    wire [R-1:0] s;
    wire         pg = ^r_r;
    generate
        for (g = 0; g < R; g = g + 1) begin : sind
            assign s[g] = ^(r_r & mascara(g));
        end
    endgenerate
    wire         uno = pg && (s < N);           // error simple en la posición s
    wire         dos = (!pg && s != 0) || (pg && s >= N);
    wire [N-1:0] uno_en_s = {{(N-1){1'b0}}, 1'b1} << s;   // decodificador
    wire [N-1:0] arreglada = r_r ^ (uno ? uno_en_s : {N{1'b0}});
    wire [K-1:0] extraido;
    generate
        for (g = 0; g < K; g = g + 1) begin : extrae
            assign extraido[g] = arreglada[posicion(g)];
        end
    endgenerate

    always @(posedge clk) begin
        pal <= c;
        corregido <= extraido;
        sindrome <= s;
        err_simple <= dv_r && uno;
        err_doble <= dv_r && dos;
        if (rst) begin
            pal_val <= 1'b0;
            dec_val_sal <= 1'b0;
        end else begin
            pal_val <= cv_r;
            dec_val_sal <= dv_r;
        end
    end
endmodule
