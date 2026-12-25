module gauss #(
    parameter ANCHO = 160,
    parameter BPP = 8
)(
    input wire clk,
    input wire rst,
    input wire val_e,
    input wire sof_e,
    input wire [BPP-1:0] pix_e,
    output reg val_s,
    output reg sof_s,
    output reg [BPP-1:0] pix_s
);

localparam ANCHO_VENTANA = 3;
localparam PELICULA_WIDTH = ANCHO + (ANCHO_VENTANA - 1);
reg [PELICULA_WIDTH*BPP-1:0] peli;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        val_s <= 0;
        sof_s <= 0;
        pix_s <= 0;
        for (integer i = 0; i < PELICULA_WIDTH; i = i + 1) begin
            peli[(i*ANCHO+BPP-1):(i*ANCHO)] <= 0;
        end
    end else begin
        if (val_e) begin
            reg [BPP-1:0] suma;
            reg [3:BPP+2] acumulado;

            for (integer i = 0; i < ANCHO_VENTANA; i = i + 1) begin
                peli[(i*ANCHO+BPP-1):(i*ANCHO)] <= pix_e;
            end

            for (integer j = 0; j < ANCHO; j = j + 1) begin
                suma = 0;
                for (integer i = 0; i < ANCHO_VENTANA; i = i + 1) begin
                    reg [BPP-1:0] p = peli[(j*ANCHO_VENTANA+i*BPP+3):(j*ANCHO_VENTANA+i*BPP)];
                    suma += (p * PELICULA_WIDTH[i]);
                end
                acumulado = (suma + 8) >> 4;
                pix_s <= {acumulado[3+BPP:4], acumulado[BPP-1:0]};
                if (j == ANCHO - 1) begin
                    val_s <= 1;
                    sof_s <= sof_e;
                end else begin
                    val_s <= 0;
                    sof_s <= 0;
                end
            end
        end else begin
            val_s <= 0;
            sof_s <= 0;
        end
    end
end

endmodule
