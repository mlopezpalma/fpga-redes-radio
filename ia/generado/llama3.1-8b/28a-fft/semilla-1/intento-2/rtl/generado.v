// fft.sv: radix-2 FFT con diezmado en frecuencia, N muestras por ciclo
module fft(
    input logic clk,
    input logic rst_n,

    // entradas
    input signed [W-1:0] xr_in,
    input signed [W-1:0] xi_in,

    // salida
    output reg signed [W-1:0] Xr_out,
    output reg signed [W-1:0] Xi_out
);

// constantes y registros
parameter N = 256;
parameter W = 16; // bits de datos complejos
parameter T = 18; // bits de factores de giro

reg signed [N-1:0] xr, xi; // entradas en orden natural

// registros para etapas
reg signed [W-1:0] sr, si, dr, di;
reg signed [W-1:0] pr, pi;

// generación de factores de giro
wire signed [T-2:0] wr, wi;
integer M = 8;
generate
    for (int i = 0; i < N; i++) begin
        if ((i + 1) == (1 << $clog2(N))) M *= 2;
        assign wr[i] = {1'b0, (wr >> T-3)}[T-2:0];
        assign wi[i] = {1'b0, (wi >> T-3)}[T-2:0];

        // carga de factores de giro desde archivo
        if ((i + 1) == M) begin
            $readmemh("rtl/w{M}.hex", wr);
            $readmemh("rtl/w{M}.hex", wi);
            M *= 2;
        end
    end
endgenerate

// función de escalado
function logic escala_bit;
    input [T-1:0] escala;
    output logic s;

    s = (escala[T-1]) & (ESCALA >= 0);
endfunction

// función de redondeo
function signed [W-1:0] mitad;
    input signed [W-1:0] v;
    output signed [W-1:0] r;

    r = v >> 1 + ((v & 1) & ((v >> 1) & 1));
endfunction

// función de saturación
function signed [W-1:0] sat;
    input signed [W-1:0] v;
    output signed [W-1:0] r;

    logic [W-2:0] lo, hi;
    assign lo = W[W-1];
    assign hi = ~lo;

    r = (v > hi) ? hi : ((v < lo) ? lo : v);
endfunction

// función de producto por W_M^k
function signed [T-2:0] producto;
    input signed [W-1:0] pr, pi;
    output signed [T-2:0] r;

    assign r = (pr + 1 << (T-3)) >> (T-2);
endfunction

// función de FFT
task fft_task;
    input logic [N-1:0] xr_in, xi_in;
    output logic [W-1:0] Xr_out, Xi_out;

    // etapas
    for (int s = $clog2(N); s >= 0; s--) begin
        // diezmado en frecuencia
        integer D = N >> (s + 1);
        wire signed [T-2:0] wrk, wri;
        assign wrk = producto(wr[D-1+:D], wi[D-1+:D]);
        assign wri = producto(-wi[D-1+:D], wr[D-1+:D]);

        // suma y resta
        assign sr = xr_in[D-1+:D] + xi_in[D-1+:D];
        assign si = xr_in[D-1+:D] - xi_in[D-1+:D];

        // escalado y redondeo
        if (ESCALA_bit(ESCALA, s)) begin
            assign sr = mitad(sr);
            assign si = mitad(si);
        end

        // saturación
        assign sr = sat(sr, W);
        assign si = sat(si, W);

        // producto por W_M^k
        assign pr = dr * wrk - di * wri;
        assign pi = dr * wri + di * wrk;

        // escalado y redondeo (otra vez)
        if (ESCALA_bit(ESCALA, s)) begin
            assign pr = producto(pr);
            assign pi = producto(pi);
        end

        // saturación
        assign pr = sat(pr, W);
        assign pi = sat(pi, W);

        // actualización de registros
        xr_in[D-1+:D] <= sr;
        xi_in[D-1+:D] <= si;

    end

endtask

// sincronización y registro de etapas
always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        xr <= 0;
        xi <= 0;
    end else begin
        xr <= {xr_in[N-1+:N]};
        xi <= {xi_in[N-1+:N]};
    end
end

// registro de salida
always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        Xr_out <= 0;
        Xi_out <= 0;
    end else begin
        fft_task(xr, xi);
        Xr_out <= Xr_out[N-1+:N];
        Xi_out <= Xi_out[N-1+:N];
    end
end

// registro de salida final
always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        // inicialización de registros
        xr <= 0;
        xi <= 0;
    end else begin
        // sincronización y registro de etapas
        fft_task(xr, xi);
    end
end

// salida final
assign Xr_out = xr[N-1+:N];
assign Xi_out = xi[N-1+:N];

endmodule
