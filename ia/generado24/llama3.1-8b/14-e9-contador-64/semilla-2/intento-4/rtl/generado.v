module contador64_avalon (
    input wire clk,
    input wire rst,

    // Avalon-MM interface
    output reg [1:0] avs_address,
    output reg [0:0] avs_read, avs_write,
    output reg [31:0] avs_writedata,
    output reg [0:0] avs_waitrequest,
    input  wire [31:0] avs_readdata
);

// Definir la constante ID dentro del módulo
localparam ID = 48'h14E9_0100;

reg [63:0] cont;
reg [63:0] sombra;
reg [1:0] en;

always @(posedge clk) begin
    if (rst) begin
        avs_address <= 0;
        avs_read <= 0;
        avs_write <= 0;
        avs_writedata <= 0;
        cont <= 0;
        sombra <= 0;
        en <= 0;
    end else begin
        if (avs_write && avs_address == 2) begin
            // Escribir la mitad baja del contador
            cont[31:0] <= avs_writedata;
            // Cargar la sombra con la mitad alta del contador
            sombra <= cont[63:32];
        end else if (avs_write && avs_address == 3) begin
            // Escribir la mitad alta del contador
            cont[63:32] <= avs_writedata;
        end else if (en) begin
            // Incrementar el contador
            cont <= cont + 1;
        end

        // Leer el valor del contador
        case (avs_address)
            0: begin
                avs_readdata <= {ID, en, cont[31:0], sombra};
            end
            2: begin
                avs_readdata <= {cont[63:32]};
            end
            default: begin
                avs_readdata <= 0;
            end
        endcase
    end

    // Avalon-MM interface (registrada con latencia 1)
    always @(posedge clk) begin
        if (!rst) begin
            avs_waitrequest <= 0;
        end else begin
            avs_address <= 0;
            avs_read <= 0;
            avs_write <= 0;
            avs_writedata <= 0;
            avs_waitrequest <= 0;
        end
    end

endmodule
