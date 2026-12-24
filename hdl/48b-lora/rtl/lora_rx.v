// Demodulador LoRa sin sincronismo (48b): dechirp con el chirp base, FFT de
// M = 2^SF puntos de 28a (hdl/28a-fft/rtl/fft.v) y el bin de mayor |X|².
// Supone los símbolos alineados desde el reset (el sincronismo es aparte).
module lora_rx #(
    parameter SF    = 7,
    parameter TABLA = "chirp_sf7.hex"
) (
    input  wire               clk,
    input  wire               rst,
    input  wire               ent_val,
    input  wire signed [15:0] ent_re,
    input  wire signed [15:0] ent_im,
    output reg                sim_val,   // un ciclo por símbolo
    output reg  [SF-1:0]      sim,       // símbolo decidido
    output reg  [32:0]        pico       // |X|² del bin ganador
);
    localparam M = 1 << SF;

    // ---- etapas 1-2: chirp base (s = 0) y la entrada retrasada 2 ciclos
    wire               c_val;
    wire signed [15:0] c_re, c_im;
    chirp #(.SF(SF), .TABLA(TABLA)) u_ref (.clk(clk), .rst(rst), .en(ent_val),
        .s({SF{1'b0}}), .pide(), .val(c_val), .ini(), .re(c_re), .im(c_im));
    reg signed [15:0] xr1, xi1, xr2, xi2;
    always @(posedge clk) begin
        xr1 <= ent_re;  xi1 <= ent_im;
        xr2 <= xr1;     xi2 <= xi1;
    end

    // ---- etapa 3: x·conj(c) con cuatro productos de 16 × 16
    reg signed [32:0] pr, pi;
    reg               m_val;
    always @(posedge clk) begin
        pr    <= xr2 * c_re + xi2 * c_im;
        pi    <= xi2 * c_re - xr2 * c_im;
        m_val <= rst ? 1'b0 : c_val;
    end

    // ---- etapa 4: redondeo, quita 15 bits y satura a 16
    function signed [15:0] red(input signed [32:0] v);
        reg signed [32:0] u;
        begin
            u   = (v + 33'sd16384) >>> 15;
            red = (u > 32767) ? 16'sd32767 : (u < -32768) ? -16'sd32768 : u[15:0];
        end
    endfunction
    reg signed [15:0] dr, di;
    reg               d_val;
    always @(posedge clk) begin
        dr    <= red(pr);
        di    <= red(pi);
        d_val <= rst ? 1'b0 : m_val;
    end

    // ---- etapa 5: FFT de M puntos, escalada (X/M), salida en orden natural
    wire               f_val;
    wire [SF-1:0]      f_k;
    wire signed [15:0] f_re, f_im;
    fft #(.N(M), .W(16), .ESCALA(-1), .INVERSA(0)) u_fft (.clk(clk), .rst(rst),
        .ent_val(d_val), .ent_re(dr), .ent_im(di), .sal_val(f_val), .sal_ini(),
        .sal_k(f_k), .sal_re(f_re), .sal_im(f_im));

    // ---- etapa 6: |X|² con dos productos
    reg [32:0]   e;
    reg [SF-1:0] ek;
    reg          e_val;
    always @(posedge clk) begin
        e     <= f_re * f_re + f_im * f_im;
        ek    <= f_k;
        e_val <= rst ? 1'b0 : f_val;
    end

    // ---- etapa 7: máximo del bloque; el primero gana los empates
    reg  [32:0]   mejor;
    reg  [SF-1:0] kmejor;
    wire          nuevo = (ek == 0) || (e > mejor);
    wire [32:0]   m_sig = nuevo ? e : mejor;
    wire [SF-1:0] k_sig = nuevo ? ek : kmejor;
    always @(posedge clk) begin
        sim_val <= 1'b0;
        if (e_val) begin
            mejor  <= m_sig;
            kmejor <= k_sig;
            if (ek == M - 1) begin
                sim_val <= 1'b1;
                sim     <= k_sig;
                pico    <= m_sig;
            end
        end
        if (rst) sim_val <= 1'b0;
    end
endmodule
