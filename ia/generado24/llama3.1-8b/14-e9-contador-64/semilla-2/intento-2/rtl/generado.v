module contador64_avalon (
    input wire clk,
    input wire rst,

    // Avalon-MM interface
    output reg [1:0] avs_address,
    output reg [0:0] avs_read, avs_write,
    output reg [31:0] avs_writedata,
    input  wire [0:0] avs_waitrequest,
    output reg [31:0] avs_readdata
);

// Definir la constante ID dentro del módulo
localparam ID = 48'h14E9_0100;

reg [63:0] cont;
reg [63:0] sombra;
reg [1:0] en;

always @(posedge clk) begin
    if (rst) begin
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
    end

    // Leer el valor del contador
    case (avs_address)
        0: avs_readdata <= {ID, en, cont[31:0], sombra};
        2: avs_readdata <= {cont[63:32]};
        default: avs_readdata <= 0;
    endcase
end

// Avalon-MM interface (registrada con latencia 1)
always @(posedge clk) begin
    if (avs_address != 0 && !rst) begin
        // Leer el valor del contador
        case (avs_address)
            2: avs_readdata <= {cont[63:32]};
            default: avs_readdata <= 0;
        endcase
    end else begin
        // Escribir el valor del contador
        case (avs_address)
            1: en <= avs_writedata[1];
            2: cont[31:0] <= avs_writedata;
            default: ;
        endcase
    end
end

endmodule
