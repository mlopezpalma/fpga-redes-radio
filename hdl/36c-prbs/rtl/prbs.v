// Generador y comprobador PRBS de polinomio x^N + x^T + 1, W bits por ciclo.
// gen[W-1] es el primer bit de cada palabra (el que sale primero por la línea).
module prbs #(
    parameter N = 7,              // PRBS7: x^7 + x^6 + 1
    parameter T = 6,
    parameter W = 10
) (
    input  wire         clk,
    input  wire         rst,
    // generador
    input  wire         gen_en,
    input  wire         inyecta,  // invierte el primer bit de esta palabra
    output reg  [W-1:0] gen,
    // comprobador autosincronizado
    input  wire         chk_val,
    input  wire [W-1:0] chk,
    output reg  [W-1:0] err_pal,  // 1 donde el bit no es el que predice el LFSR
    output reg  [31:0]  errores
);
    localparam LLENADO = (N + W - 1) / W;

    // W pasos del LFSR de Fibonacci; el bucle se desenrolla al sintetizar
    reg [N-1:0] h;
    reg [N-1:0] hs;
    reg [W-1:0] p;
    reg b;
    integer i;
    always @* begin
        hs = h;
        for (i = 0; i < W; i = i + 1) begin
            b = hs[N-1] ^ hs[T-1];
            hs = {hs[N-2:0], b};
            p[W-1-i] = b;
        end
    end

    always @(posedge clk)
        if (rst) begin
            h <= {N{1'b1}};
            gen <= {W{1'b0}};
        end else if (gen_en) begin
            h <= hs;
            gen <= p ^ (inyecta ? {1'b1, {(W-1){1'b0}}} : {W{1'b0}});
        end

    // comprobador: la misma recurrencia, pero alimentada con lo recibido
    reg [N-1:0] hr;
    reg [N-1:0] hrs;
    reg [W-1:0] e;
    reg [7:0]   ne;
    integer j;
    always @* begin
        hrs = hr;
        ne = 8'd0;
        for (j = 0; j < W; j = j + 1) begin
            e[W-1-j] = chk[W-1-j] ^ hrs[N-1] ^ hrs[T-1];
            hrs = {hrs[N-2:0], chk[W-1-j]};
            ne = ne + e[W-1-j];
        end
    end

    reg [7:0] llenas;
    always @(posedge clk)
        if (rst) begin
            hr <= {N{1'b0}};
            err_pal <= {W{1'b0}};
            errores <= 32'd0;
            llenas <= 8'd0;
        end else if (chk_val) begin
            hr <= hrs;
            err_pal <= e;
            if (llenas < LLENADO)
                llenas <= llenas + 8'd1;
            else
                errores <= errores + ne;
        end
endmodule
