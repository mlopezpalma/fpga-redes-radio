module crc32_d32 (
    input wire clk,
    input wire rst,
    input wire inicio,
    input wire [31:0] dato,
    input wire dato_val,
    output reg [31:0] crc,
    output reg residuo_ok
);

parameter W = 32;
parameter D = 32;
localparam POLY = 469593872; // 0x04C11DB7
localparam INIT = 4294967295; // 0xFFFFFFFF
localparam XOROUT = 3752044736; // 0xDEBB20E3
localparam REFLEJADO = 1;
localparam RESIDUO = 3752044736; // 0xDEBB20E3

wire [W-1:0] crc_reg;

crc_paralelo #(
    .W(W),
    .D(D),
    .POLY(POLY),
    .INIT(INIT),
    .XOROUT(XOROUT),
    .REFLEJADO(REFLEJADO),
    .RESIDUO(RESIDUO)
) u_crc (
    .clk(clk),
    .rst(rst),
    .inicio(inicio),
    .dato(dato[7:0]), // Ordenar los bytes
    .dato_val(dato_val),
    .crc(crc_reg),
    .residuo_ok(residuo_ok)
);

assign crc = ~crc_reg;

endmodule

module crc_paralelo #(
    parameter W = 32,
    parameter D = 32,
    parameter POLY = 469593872,
    parameter INIT = 4294967295,
    parameter XOROUT = 3752044736,
    parameter REFLEJADO = 1,
    parameter RESIDUO = 3752044736
) (
    input wire clk,
    input wire rst,
    input wire inicio,
    input wire [D-1:0] dato,
    input wire dato_val,
    output reg [W-1:0] crc,
    output reg residuo_ok
);

reg [W-1:0] crc_reg;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        crc_reg <= INIT;
        residuo_ok <= 0;
    end else if (inicio) begin
        crc_reg <= INIT;
        residuo_ok <= 0;
    end else if (dato_val) begin
        // Procesar los datos de 32 bits en 4 bytes de 8 bits cada uno
        for (integer i = D-1; i >= 0; i = i - 8) begin
            reg [W-1:0] crc_next;
            
            if (REFLEJADO == 1) begin
                crc_next = {crc_reg[31:1], ~crc_reg[0]};
            end else begin
                crc_next = {crc_reg[W-2:0], ~crc_reg[W-1]};
            end
            
            for (integer j = 7; j >= 0; j = j - 1) begin
                if (((dato[i +: 8] >> j) & 1) ^ crc_next[W-1]) begin
                    crc_next = crc_next ^ POLY;
                end
            end
            
            // Actualizar el registro de CRC con los resultados del byte actual
            crc_reg <= crc_next;
        end
        
        residuo_ok <= 1;
    end else begin
        crc_reg <= crc_reg;
        residuo_ok <= 0;
    end
end

assign crc = ~crc_reg;

endmodule
