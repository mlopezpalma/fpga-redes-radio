module contador64_avalon(
    // Avalon-MM interface
    input  wire [1:0] avs_address,
    output reg [31:0] avs_readdata,

    // Reset y reloj
    input  wire clk,
    input  wire rst,

    // E/S de datos
    input  wire [31:0] avs_writedata,
    output reg        avs_waitrequest,

    // Lectura y escritura
    output reg        avs_read,
    output reg        avs_write
);

// Registros para la lectura atómica de 64 bits
reg [63:0] cont;
reg [31:0] sombra;

// Registro para el control del contador
reg [1:0] en;

// Máscara para los 32 bits más significativos
localparam M32 = (1 << 32) - 1;
localparam M64 = (1 << 64) - 1;

// Mapeo de palabras
parameter ID = 16'h14E9_0100;
parameter CTRL = 2'b00;
parameter CONT_LO = 2'b01;
parameter CONT_HI = 2'b10;

always @(posedge clk)
begin
    if (rst)
        begin
            cont <= 64'd0;
            sombra <= 32'd0;
            en <= 2'd0;
        end
    else
        case (avs_address[1:0])
            CTRL:
                if (avs_write)
                    en <= avs_writedata[1];
            CONT_LO:
                begin
                    if (avs_write)
                        sombra <= cont[31:0] | (cont[63:32] << 32);
                    avs_readdata <= {ID, en, cont[31:0], sombra};
                end
            CONT_HI:
                begin
                    if (avs_write)
                        cont <= (cont & M32 | avs_writedata << 32) & M64;
                    avs_readdata <= {ID, en, sombra, cont};
                end
        endcase

    // Incrementar el contador si está habilitado
    if (en[1])
        cont <= (cont + 1) & M64;

end

// Avalon-MM interface
assign avs_waitrequest = 0;
assign avs_read = 1'b1; // Lectura siempre activa
assign avs_write = avs_address == CTRL && avs_writedata != 32'h00000000; // Escritura solo en modo control y no con valor cero
endmodule
