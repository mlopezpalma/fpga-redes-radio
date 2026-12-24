// Modulador OFDM (48a): 64 subportadoras (48 datos QPSK, 4 pilotos, 12 nulas),
// la IFFT de 64 puntos de 28a (hdl/28a-fft/rtl/ifft64.v) y prefijo cíclico de 16.
// Trama de 80 ciclos: la IFFT avanza en 64 y la salida da una muestra por ciclo.
module ofdm_tx #(
    parameter A  = 16384,                // I y Q de un dato QPSK: ±A
    parameter AP = 23170                 // piloto real ±AP (A·√2)
) (
    input  wire               clk,
    input  wire               rst,
    input  wire [1:0]         d,         // dato QPSK: se lee cuando pide = 1
    output wire               pide,
    output reg                sal_val,   // muestra válida
    output reg                sal_ini,   // primera muestra (prefijo) del símbolo
    output reg  signed [15:0] sal_re,
    output reg  signed [15:0] sal_im
);
    // ---- etapa 1: subportadora k = t (t < 64) y su valor; t = 64…79, pausa
    reg        run;
    reg  [6:0] t;
    wire [5:0] k     = t[5:0];
    wire       carga = run & ~t[6];
    wire       nula  = (k == 0) || (k >= 27 && k <= 37);
    wire       pil   = (k == 7) || (k == 21) || (k == 43) || (k == 57);
    assign pide = carga & ~nula & ~pil;

    reg               x_val;
    reg signed [15:0] x_re, x_im;
    always @(posedge clk) begin
        if (rst) begin
            run   <= 1'b0;
            t     <= 7'd0;
            x_val <= 1'b0;
        end else begin
            run   <= 1'b1;
            x_val <= carga;
            if (run) t <= (t == 7'd79) ? 7'd0 : t + 7'd1;
        end
        x_re <= nula ? 16'sd0 : pil ? ((k == 21) ? -AP : AP) : (d[1] ? -A : A);
        x_im <= (nula | pil) ? 16'sd0 : (d[0] ? -A : A);
    end

    // ---- etapa 2: IFFT de 64 puntos, salida en orden natural (y_k)
    wire              y_val, y_ini;
    wire [5:0]        y_k;
    wire signed [15:0] y_re, y_im;
    ifft64 u_ifft (.clk(clk), .rst(rst), .ent_val(x_val), .ent_re(x_re),
                   .ent_im(x_im), .sal_val(y_val), .sal_ini(y_ini), .sal_k(y_k),
                   .sal_re(y_re), .sal_im(y_im));

    // ---- etapa 3: doble memoria de 2 × 64 palabras; se escribe una mitad
    // mientras se lee la otra: muestras 48…63 (prefijo) y después 0…63
    reg [31:0] mem [0:127];
    reg        hw, hr, lee;              // mitad escrita, mitad leída, leyendo
    reg  [6:0] r;                        // 0…79: muestra de salida
    wire [5:0] ar = (r < 7'd16) ? r[5:0] + 6'd48 : r[5:0] - 6'd16;
    reg [31:0] q;
    reg        v1, i1;
    always @(posedge clk) begin
        if (y_val) mem[{hw, y_k}] <= {y_re, y_im};
        q  <= mem[{hr, ar}];             // lectura síncrona: BRAM
        v1 <= lee;
        i1 <= lee & (r == 7'd0);
        if (rst) begin
            hw  <= 1'b0;
            hr  <= 1'b0;
            lee <= 1'b0;
            r   <= 7'd0;
            v1  <= 1'b0;
        end else if (y_val && y_k == 6'd63) begin   // símbolo completo
            hw  <= ~hw;
            hr  <= hw;
            lee <= 1'b1;
            r   <= 7'd0;
        end else if (lee) begin
            r   <= r + 7'd1;
            if (r == 7'd79) lee <= 1'b0;
        end
    end

    // ---- etapa 4: registro de salida
    always @(posedge clk) begin
        sal_val <= rst ? 1'b0 : v1;
        sal_ini <= rst ? 1'b0 : i1;
        sal_re  <= q[31:16];
        sal_im  <= q[15:0];
    end
endmodule
