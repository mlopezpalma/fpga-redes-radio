module udp_tx_suma(
    input  wire          clk,
    input  wire          rst,
    input  wire [7:0]    dir,
    input  wire [31:0]   dato,
    output reg           envia,
    output reg           ocupado,
    output wire          txd,
    output wire          tx_en
);

reg [15:0] suma_carga;
reg [15:0] suma_udp;

always @(dato or dir) begin
    if (dir == 8'd1) begin
        // La primera dirección de la trama es la cabecera UDP
        suma_carga = {16'h0100, dato[15:0]};
    end else if (dir == 8'd2) begin
        // Las siguientes direcciones son la carga de la trama
        suma_carga = {suma_carga, dato};
    end
end

always @(dato or dir) begin
    // Pseudocabecera
    reg [15:0] pseudocabecera;
    pseudocabecera = {16'h45, 8'd00, 12'h0001, 16'h4000};
    
    // Cabecera UDP
    reg [15:0] cabecera_udp;
    cabecera_udp = {16'h0000, 16'h0000, 16'h0000, 16'h0000};
    
    // Carga
    suma_carga = suma_carga; // La carga se calcula en el combinador anterior
    
    // Sumar las partes constantes y la carga para obtener la suma de UDP
    suma_udp = {pseudocabecera, cabecera_udp, suma_carga};
end

// Combinador para determinar si se debe transmitir una trama
always @(suma_udp) begin
    if (suma_udp == 16'h0000) begin
        envia = 1;
        ocupado = 0;
        txd = 1;
        tx_en = 1;
    end else begin
        envia = 0;
        ocupado = 1;
        txd = 0;
        tx_en = 0;
    end
end

endmodule // udp_tx_suma
