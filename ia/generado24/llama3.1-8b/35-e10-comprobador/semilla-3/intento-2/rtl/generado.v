module comprueba_fcs(
    input  wire clk,
    input  wire rst,
    input  wire [7:0] rxd,
    input  wire rx_dv,
    output reg bueno
);

// Registro del CRC-32 de Ethernet
reg [31:0] crc;

// Módulo para calcular el CRC-32 de Ethernet
module crc_calculator(
    input  wire clk,
    input  wire rst,
    input  wire [7:0] byte,
    output wire [31:0] crc_out
);
    reg [3:0] state;
    reg [31:0] crc;

    always @(posedge clk) begin
        if (rst) begin
            state <= 0;
            crc <= 32'h00000000;
        end else begin
            case (state)
                4'd0: begin
                    crc <= {^crc, byte};
                    state <= 4'd1;
                end
                4'd1: begin
                    crc <= {^crc[28:16], ^byte, crc[15:0]};
                    state <= 4'd2;
                end
                4'd2: begin
                    crc <= {^crc[24:8], crc[7:0]};
                    state <= 4'd3;
                end
                4'd3: begin
                    crc <= {^crc, crc};
                    state <= 4'd0;
                end
            endcase
        end
    end

    assign crc_out = crc;
endmodule // crc_calculator

// Instancia del módulo crc_calculator
wire [31:0] crc_out;
crc_calculator crc_calc(.clk(clk), .rst(rst), .byte({rxd[7:4], rxd[3:0]}));

always @(posedge clk) begin
    if (rx_dv) begin
        // Preámbulo y SFD
        for (int i = 0; i < 8; i++) begin
            crc <= {^crc, {rxd[i], rxd[i]}};
        end

        // CRC-32 de Ethernet
        for (int i = 0; i < 46; i++) begin
            if (i == 3) crc_calc.byte <= {rxd[7:4], rxd[3:0]};
            else crc_calc.byte <= {rxd[i*4+3], rxd[i*4+2], rxd[i*4+1], rxd[i*4]};
            crc <= {^crc, crc_out};
        end

        // Pulso fin con bueno a 1 si el registro del CRC vale el residuo 0xDEBB20E3
        if (crc == 32'hDEBB20E3) begin
            bueno <= 1;
        end else begin
            bueno <= 0;
        end
    end else begin
        bueno <= 0;
    end
end

endmodule // comprueba_fcs
