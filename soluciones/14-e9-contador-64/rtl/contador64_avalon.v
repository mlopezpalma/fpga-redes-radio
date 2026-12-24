// Solución 14-e9: contador de 64 bits como agente Avalon-MM de 32 bits, con
// lectura atómica. Mapa (direcciones de palabra):
//   0 ID       solo lectura, 0x14E9_0100
//   1 CTRL     bit 0 cuenta; escribir el bit 1 a 1 borra el contador
//   2 CONT_LO  lee cont[31:0] y guarda cont[63:32] en la sombra; escribirlo carga
//   3 CONT_HI  lee la sombra; escribirlo carga cont[63:32]
// Sin espera (waitrequest = 0) y con latencia de lectura fija de un ciclo.
module contador64_avalon (
    input  wire        clk,
    input  wire        rst,
    input  wire [1:0]  avs_address,
    input  wire        avs_read,
    input  wire        avs_write,
    input  wire [31:0] avs_writedata,
    output wire        avs_waitrequest,
    output reg  [31:0] avs_readdata
);
    reg [63:0] cont;
    reg [31:0] sombra;
    reg        en;
    assign avs_waitrequest = 1'b0;

    always @(posedge clk) begin
        if (rst) begin
            cont <= 0; sombra <= 0; en <= 1'b0; avs_readdata <= 0;
        end else begin
            if (avs_read)
                case (avs_address)
                    2'd0: avs_readdata <= 32'h14E9_0100;
                    2'd1: avs_readdata <= {31'd0, en};
                    2'd2: begin
                        avs_readdata <= cont[31:0];
                        sombra       <= cont[63:32]; // otra mitad, mismo ciclo
                    end
                    2'd3: avs_readdata <= sombra;
                endcase
            if (avs_write && avs_address == 2'd1) begin
                en <= avs_writedata[0];
                if (avs_writedata[1])
                    cont <= 0;
            end else if (avs_write && avs_address == 2'd2)
                cont[31:0] <= avs_writedata;
            else if (avs_write && avs_address == 2'd3)
                cont[63:32] <= avs_writedata;
            else if (en)
                cont <= cont + 1'b1;
        end
    end
endmodule
