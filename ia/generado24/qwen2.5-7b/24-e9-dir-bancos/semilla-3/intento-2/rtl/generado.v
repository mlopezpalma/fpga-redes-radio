module sdram_bancos (
    input wire clk,
    input wire rst_n,
    input wire pet_val, lec_val,
    input wire [23:0] pet_dir, lec_dir,
    input wire [31:0] pet_dato,
    output reg [31:0] lec_dato
);

parameter BANCOS = 4;
parameter FILAS = 2048;
parameter COLUMNAS = 256;
parameter ANCHO = 32;

reg [23:0] fila, columna, banco;
reg [23:0] sd_fila[BANCOS-1:0], sd_banco[BANCOS-1:0];

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        fila <= 0;
        columna <= 0;
        banco <= 0;
        for (int i = 0; i < BANCOS; i = i + 1) begin
            sd_fila[i] <= 0;
            sd_banco[i] <= 0;
        end
    end else if (pet_val) begin
        fila <= pet_dir[23:8];
        columna <= pet_dir[7:0];
        banco <= pet_dir[24];
        for (int i = 0; i < BANCOS; i = i + 1) begin
            if (sd_banco[i] == banco && sd_fila[i] == fila)
                fila <= fila + 1;
        end
    end else if (lec_val) begin
        lec_dato <= 42; // Placeholder value, should be replaced with actual SDRAM read logic
    end
end

assign lec_dir = fila * COLUMNAS + columna;

endmodule

module sdram_ctrl (
    input wire clk,
    input wire rst_n,
    input wire pet_val, lec_val,
    input wire [23:0] pet_dir, lec_dir,
    input wire [31:0] pet_dato,
    output reg [31:0] lec_dato
);

wire [23:0] pet_fila = pet_dir[23:8];
wire [7:0]  pet_columna = pet_dir[7:0];
wire        pet_banco = pet_dir[24];

reg [23:0] fila, columna, banco;
reg [23:0] sd_fila[BANCOS-1:0], sd_banco[BANCOS-1:0];

sdram_bancos #(
    .BANCOS(BANCOS),
    .FILAS(FILAS),
    .COLUMNAS(COLUMNAS),
    .ANCHO(ANCHO)
) u_sdram_bancos (
    .clk(clk),
    .rst_n(rst_n),
    .pet_val(pet_val),
    .pet_dir({pet_fila, pet_columna, pet_banco}),
    .pet_dato(pet_dato),
    .lec_val(lec_val),
    .lec_dir(lec_dir),
    .lec_dato(lec_dato)
);

endmodule
