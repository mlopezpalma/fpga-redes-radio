module comprueba_fcs(
    input  wire clk,
    input  wire rst,
    input  wire [7:0] rxd,
    input  wire rx_dv,
    output reg bueno
);

// Registro del CRC-32 de Ethernet
reg [31:0] crc;

always @(posedge clk) begin
    if (rst) begin
        crc <= 32'h00000000;
    end else begin
        // Preámbulo y SFD
        for (int i = 0; i < 8; i++) begin
            crc <= {^crc, {rxd[i], rxd[i]}};
        end

        // CRC-32 de Ethernet
        for (int i = 8; i < 46; i++) begin
            if (i == 3) begin
                crc <= {^crc, {rxd[7:4], rxd[3:0]}};
            end else begin
                crc <= {^crc, {rxd[i*4+3], rxd[i*4+2], rxd[i*4+1], rxd[i*4]}};
            end
        end

        // Pulso fin con bueno a 1 si el registro del CRC vale el residuo 0xDEBB20E3
        if (crc == 32'hDEBB20E3) begin
            bueno <= 1;
        end else begin
            bueno <= 0;
        end
    end

    // Pulso fin con bueno a 1 si rx_dv es activo y el registro del CRC vale el residuo 0xDEBB20E3
    if (rx_dv && crc == 32'hDEBB20E3) begin
        bueno <= 1;
    end else begin
        bueno <= 0;
    end
end

endmodule // comprueba_fcs
