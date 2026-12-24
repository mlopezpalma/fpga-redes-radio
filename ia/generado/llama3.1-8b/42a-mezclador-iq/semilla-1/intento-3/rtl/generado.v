// Mezclador_IQ.v
module mezclador_iq (
    input wire clk,
    input wire rst,
    input wire signed [11:0] x, // Utilizo 12 bits como máximo
    output reg signed [13:0] i,
    output reg signed [13:0] q
);

// NCO con latencia 4 ciclos
parameter N = 32;
parameter P = 12;
parameter A = 16;

reg [A-1:0] s; // seno
reg [A-1:0] c; // coseno

nco #(.N(N), .P(P), .A(A)) nco (
    .clk(clk),
    .rst(rst),
    .fcw(32'd1_000_000), // Corregido a 32 bits
    .s(s),
    .c(c)
);

// Retraso de 4 ciclos
reg [11:0] x_retrasado;
always @(posedge clk) begin
    if (rst) begin
        x_retrasado <= 0;
    end else begin
        x_retrasado <= x;
    end
end

// Multiplicación y redondeo
reg signed [13:0] producto_i;
reg signed [13:0] producto_q;

always @(posedge clk) begin
    if (rst) begin
        producto_i <= 0;
        producto_q <= 0;
    end else begin
        producto_i <= ((x_retrasado * c) + (1 << 14)) >>> 15;
        producto_q <= ((1 << 14) - (x_retrasado * s)) >>> 15;
    end
end

// Registros de latencia 6 ciclos
reg signed [13:0] i_reg;
reg signed [13:0] q_reg;

always @(posedge clk) begin
    if (rst) begin
        i_reg <= 0;
        q_reg <= 0;
    end else begin
        if (i_reg == 0 && q_reg == 0) begin
            i_reg <= producto_i;
            q_reg <= producto_q;
        end
    end
end

// Salidas
assign i = i_reg;
assign q = q_reg;

endmodule
