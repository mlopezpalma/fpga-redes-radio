module comprueba_fcs (
    input wire clk,
    input wire rst,
    input wire [7:0] rxd,
    input wire rx_dv,
    output reg fin_bueno
);

// Parámetros del CRC-32 Ethernet
parameter DEBB = 32'hDEBB20E3;

// Registro para almacenar el CRC recibido
reg [31:0] crc_recepcion;

// Inicialización del registro de CRC
always @(posedge clk or posedge rst) begin
    if (rst) begin
        crc_recepcion <= 32'h0;
    end else begin
        // Procesamiento del FCS después del SFD
        if (rx_dv && (crc_recepcion == 32'hDEBB20E3)) begin
            fin_bueno <= 1'b1;
        end else if (rx_dv) begin
            // Implementación simplificada de CRC-32 Ethernet (no completo)
            crc_recepcion <= {rxd, crc_recepcion[30:0]};
        end else begin
            fin_bueno <= 1'b0;
        end
    end
end

endmodule
