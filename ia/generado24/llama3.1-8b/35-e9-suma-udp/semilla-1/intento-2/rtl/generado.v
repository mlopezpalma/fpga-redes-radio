// Módulo udp_tx_suma: emisor de tramas UDP con suma de la carga
module udp_tx_suma(
    input  wire          clk,
    input  wire          rst,
    input  wire [7:0]    dir,
    input  wire [31:0]   dato,
    output reg           envia,
    output reg           ocupado,
    output wire          txd,
    output wire          tx_en,

    // Parámetros de configuración
    parameter LONG = 16'd1024,      // Tamaño máximo de la memoria RAM (bytes)
    parameter AW = 10,              // Ancho de palabra de la memoria RAM (bits)
    parameter REG_RAM = 1,           // Número de registros en la memoria RAM
    parameter MAC_DST = 'h12345678, // Dirección MAC destino (hexadecimal)
    parameter MAC_SRC = 'h90123456, // Dirección MAC origen (hexadecimal)
    parameter IP_SRC = 'hC0A80001,  // Dirección IP origen (dotted decimal)
    parameter IP_DST = 'h0A000020,  // Dirección IP destino (dotted decimal)
    parameter PUERTO_SRC = 16'd1234,     // Número de puerto origen
    parameter PUERTO_DST = 16'd5678,     // Número de puerto destino
    parameter TTL = 16'd64              // Tiempo de vida de la trama (segundos)

);

// Registros para almacenar la suma de la carga
reg [15:0] suma_carga;

// Combinadores para calcular la suma de la carga
always @(dato or dir) begin
    if (dir == 8'd1) begin
        // La primera dirección de la trama es la cabecera UDP
        suma_carga = {16'h0100, dato[15:0]};
    end else if (dir == 8'd2) begin
        // Las siguientes direcciones son la carga de la trama
        suma_carga = {suma_carga, dato};
    end
end

// Combinador para calcular la suma de UDP (pseudocabecera + cabecera UDP + carga)
reg [15:0] suma_udp;
always @(MAC_DST or MAC_SRC or IP_SRC or IP_DST or PUERTO_SRC or PUERTO_DST or TTL) begin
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

// Combinador para calcular la suma de UDP (complemento a 1)
reg [15:0] suma_udp_comp;
always @(suma_udp) begin
    // Complementar a 1 la suma de UDP
    suma_udp_comp = ~suma_udp + 16'h0001;
end

// Módulo para transmitir las tramas
module udp_tx(
    input  wire          clk,
    input  wire          rst,
    input  wire [7:0]    dir,
    input  wire [31:0]   dato,
    output reg           envia,
    output reg           ocupado,
    output wire          txd,
    output wire          tx_en
);

    // Combinador para determinar si se debe transmitir una trama
    always @(suma_udp_comp or suma_carga) begin
        if (suma_udp_comp == 16'h0000) begin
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

endmodule // udp_tx

// Instancia el módulo udp_tx_suma con el módulo udp_tx
udp_tx_suma u_udp_tx_suma(
    .clk(clk),
    .rst(rst),
    .dir(dir),
    .dato(dato),
    .envia(envia),
    .ocupado(ocupado),
    .txd(txd),
    .tx_en(tx_en)
);

// Instancia el módulo udp_tx
udp_tx u_udp_tx(
    .clk(clk),
    .rst(rst),
    .dir(dir),
    .dato(dato),
    .envia(envia),
    .ocupado(ocupado),
    .txd(txd),
    .tx_en(tx_en)
);
