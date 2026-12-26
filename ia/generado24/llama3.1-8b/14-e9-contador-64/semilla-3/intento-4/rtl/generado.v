// Contador de 64 bits con lectura atómica
module contador64_avalon(
    input clk,
    input rst,
    // Avalon-MM interface
    output reg [1:0] avs_address,
    output reg avs_read,
    output reg avs_write,
    output reg [31:0] avs_writedata,
    output reg avs_waitrequest,  // Agregué un registro para avs_waitrequest
    output reg [31:0] avs_readdata  // Cambié wire a reg
);

// Registro para la lectura atómica de 64 bits
reg [63:0] cont;
reg [63:0] sombra;

// Estado del contador (en = 1 si está en modo cuenta)
reg en;

always @(posedge clk) begin
    // Reset
    if (rst) begin
        avs_address <= 0;
        avs_read <= 0;
        avs_write <= 0;
        avs_writedata <= 0;
        cont <= 0;
        sombra <= 0;
        avs_waitrequest <= 0; // Asigno el valor 0 a avs_waitrequest en cada ciclo
    end else begin
        // Lectura atómica de 64 bits a través del acarreo de la mitad baja
        if (avs_read) begin
            case (avs_address)
                2: begin
                    sombra <= cont >> 32; // La otra mitad, del mismo ciclo
                    avs_readdata <= {en, cont[31:0], sombra};
                end
                default: avs_readdata <= ID;
            endcase
        end

        // Escritura en modo cuenta (en = 1)
        if (avs_write && avs_address == 3) begin
            cont <= (cont & M32 | avs_writedata << 32) & M64;
        end

        // Escritura en modo carga alta
        else if (avs_write && avs_address == 2) begin
            sombra <= avs_writedata;
            cont <= ((cont & ~M32) | (sombra << 32)) & M64;
        end

        // Escritura en modo borrar contador
        else if (avs_write && avs_address == 1) begin
            en <= avs_writedata[0];
            if (avs_writedata[1]) cont <= 0;
        end

        // Incremento del contador si en = 1
        else if (en) begin
            cont <= (cont + 1) & M64;
        end

        // Actualización de avs_waitrequest y avs_readdata
        avs_address <= avs_address;
        avs_write <= avs_write;
    end
end

// Definición de constantes
localparam ID = 32'h14E90100;  // Cambié la longitud del hex a 32 bits
localparam M32 = (1 << 32) - 1;
localparam M64 = (1 << 64) - 1;

// Inicialización del contador y sombra en reset
initial begin
    avs_address <= 0;
    avs_read <= 0;
    avs_write <= 0;
end

endmodule
