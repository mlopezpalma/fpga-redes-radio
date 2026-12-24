module espectrograma(
    input  wire clk,
    input  wire rst_n,

    // Entradas de datos
    input  wire [15:0] x,

    // Salidas de datos
    output reg [(16*8+3):0] banda,

    // Entrada de control
    input  wire ent_val,

    // Salida de estado
    output reg [7:0] L,
    output reg [(23-1):0] E
);

reg [15:0] x_reg;
reg [(16*8+3):0] banda_reg;
reg [7:0] L_reg;
reg [(23-1):0] E_reg;

initial begin
    // Inicialización de los registros
    x_reg = 0;
    banda_reg = 0;
    L_reg = 0;
    E_reg = 0;
end

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        x_reg <= 0;
        banda_reg <= 0;
        L_reg <= 0;
        E_reg <= 0;
    end else if (ent_val) begin
        reg [16:0] n, h, v;
        // Calculo de la ventana Hanning
        hann hann_inst(.n(n), .h(h));
        v = x + {14{h[15]}}, h[14:0];
        v >>>= 15;

        // Calculo de la banda y el estado E
        if (k == 0) begin
            dentro = 1;
            primero = 0;
            último = 255;
            banda_reg[(16*8+3):8] = {detrás, 16'h0000};
        end else if (k < 127) begin
            dentro = 0;
            primero = k;
            últim = 255;
            banda_reg[(16*8+3):8] = {16'hffff, 16'h0000};
        end else begin
            dentro = 0;
            primero = 0;
            último = k-1;
            banda_reg[(16*8+3):8] = {16'hffff, 16'h0000};
        end

        // Calculo de L (log2 de Mitchell)
        L_reg = min(8*k + 3, 255);
    end
end

// Salidas del módulo
assign E = E_reg;
assign banda = banda_reg;

wire [15:0] x;
wire [(16*8+3):0] banda;
wire [7:0] L;
wire [(23-1):0] E;
wire [(16*8+3):0] re, im;
wire [(16*8+3):0] h;
wire [16:0] n;
wire [15:0] v;

module hann(
    input  wire [16:0] n,
    output wire [16:0] h
);
    assign h = (n[15] == 0) ? 17'h00000 : {16'h7fff, (hann_hex[n])};
endmodule

wire [(23-1):0] re;
wire [(23-1):0] im;

reg [(23-1):0] k;
initial begin
    // Inicialización de la variable temporal
    k = 0;
end

always @(posedge clk) begin
    if (k < 128) begin
        k <= k + 1;
    end else begin
        k <= 0;
    end
end
