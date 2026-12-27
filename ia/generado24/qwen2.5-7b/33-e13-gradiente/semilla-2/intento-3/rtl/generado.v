module gradiente #(parameter ANCHO=160, parameter BPP=8) (
    input wire clk,
    input wire rst,
    input wire val_e,
    input wire sof_e,
    input wire [BPP-1:0] pix_e,
    output reg val_s,
    output reg sof_s,
    output reg [BPP-1:0] pix_s,
    output reg dentro
);
    parameter ANCHO_3 = ANCHO * 3;
    reg [ANCHO_3*BPP-1:0] ventana;
    reg [2:0] fila, columna;

    always @(posedge clk) begin
        if (rst) begin
            val_s <= 0;
            sof_s <= 0;
            dentro <= 0;
            pix_s <= 4'b0; // Inicializar pix_s con un valor de 4 bits a 0
        end else begin
            if (val_e) begin
                ventana3x3 #(.ANCHO(ANCHO), .BPP(BPP)) ventana3x3_inst (
                    .clk(clk),
                    .rst(rst),
                    .val_e(val_e),
                    .sof_e(sof_e),
                    .pix_e(pix_e),
                    .val_s(windows_val_s),
                    .sof_s(windows_sof_s),
                    .dentro(windows_dentro),
                    .ventana(ventana)
                );
                fila <= 0;
                columna <= 0;
            end
            if (windows_val_s) begin
                if (!windows_dentro) begin
                    val_s <= 0;
                    sof_s <= 0;
                    pix_s <= 4'b0; // Inicializar pix_s con un valor de 4 bits a 0
                end else begin
                    val_s <= 1;
                    sof_s <= windows_sof_s;
                    dentro <= windows_dentro;
                    pix_s <= ventana[3*fila + columna*BPP +: BPP];
                    fila <= fila + 1;
                    if (fila == 3) begin
                        fila <= 0;
                        columna <= columna + 1;
                    end
                end
            end else begin
                val_s <= 0;
                sof_s <= 0;
                dentro <= 0;
                pix_s <= 4'b0; // Inicializar pix_s con un valor de 4 bits a 0
            end
        end
    end

endmodule
