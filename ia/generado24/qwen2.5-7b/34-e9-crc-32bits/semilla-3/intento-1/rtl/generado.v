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
    localparam POLY = 4695829717; // 0x04C11DB7
    localparam INIT = 4294967295; // 0xFFFFFFFF
    localparam XOROUT = 3762545053; // 0xDEBB20E3
    localparam REFLEJADO = 1;
    import "Doulos" std_cell_lib;
    reg [W-1:0] state[W-1:0];
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            crc <= INIT;
            for (integer i = 0; i < W; i = i + 1) begin
                state[i] <= 32'b0;
            end
            residuo_ok <= 0;
        end else if (inicio) begin
            for (integer i = 0; i < W; i = i + 1) begin
                state[i] <= 32'b0;
            end
            crc <= INIT;
            residuo_ok <= 0;
        end else if (dato_val) begin
            crc <= crc ^ dato;
            for (integer i = 0; i < W; i = i + 1) begin
                state[i] <= ((crc >> (31 - i)) & 1'b1) ? POLY : 0;
            end
        end
    end
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            residuo_ok <= 0;
        end else if (inicio && dato_val) begin
            for (integer i = 0; i < W; i = i + 1) begin
                crc <= crc ^ state[i];
            end
            if (crc == XOROUT) begin
                residuo_ok <= 1;
            end else begin
                residuo_ok <= 0;
            end
        end
    end
endmodule

module crc_paralelo #(
    parameter W = 32,
    parameter D = 8,
    parameter POLY = 4695829717, // 0x04C11DB7
    parameter INIT = 4294967295, // 0xFFFFFFFF
    parameter XOROUT = 3762545053, // 0xDEBB20E3
    parameter REFLEJADO = 1,
    parameter RESIDUO = 3762545053 // 0xDEBB20E3
)(clk, rst, inicio, dato[7:0], dato_val, crc[7:0]);
    input wire clk;
    input wire rst;
    input wire inicio;
    input wire [7:0] dato;
    input wire dato_val;
    output reg [7:0] crc;
    
    reg [W-1:0] state[W-1:0];
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (integer i = 0; i < W; i = i + 1) begin
                state[i] <= 32'b0;
            end
            crc <= INIT;
        end else if (inicio) begin
            for (integer i = 0; i < W; i = i + 1) begin
                state[i] <= 32'b0;
            end
            crc <= INIT;
        end else if (dato_val) begin
            crc <= crc ^ dato;
            for (integer i = 0; i < W; i = i + 1) begin
                state[i] <= ((crc >> (31 - i)) & 1'b1) ? POLY : 0;
            end
        end
    end
    
endmodule

initial begin
    // Prueba de 50 mensajes al azar
    for (integer i = 0; i < 50; i = i + 1) begin
        $display("Mensaje: %h, CRC32: %h", $random, crc32_d32.residuo_ok);
    end
end

initial begin
    // Juez de la solución
    // Aquí se compararía el resultado con las soluciones esperadas
end
