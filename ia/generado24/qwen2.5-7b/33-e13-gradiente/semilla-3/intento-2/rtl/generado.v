module gradiente #(parameter ANCHO=160, parameter BPP=8) (
    input wire clk,
    input wire rst,
    input wire val_e,
    input wire sof_e,
    input wire [7:0] pix_e,
    output reg val_s,
    output reg sof_s,
    output reg [7:0] pix_s,
    output reg dentro
);
    parameter N = 9;
    reg [15:0] ventana[N-1:0];
    wire [15:0] w;
    wire dentro_ventana;

    ventana3x3 #(.ANCHO(ANCHO), .BPP(BPP)) ventana3x3_inst (
        .clk(clk),
        .rst(rst),
        .val_e(val_e),
        .sof_e(sof_e),
        .pix_e(pix_e),
        .val_s(val_s),
        .sof_s(sof_s),
        .dentro(dentro_ventana),
        .ventana(w)
    );

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            val_s <= 0;
            sof_s <= 0;
            dentro <= 0;
            pix_s <= 8'd0;
        end else if (val_e) begin
            ventana[8] <= w; // Actualiza la ventana con el nuevo píxel
            if (sof_e) begin
                val_s <= 1;
                sof_s <= 1;
                dentro <= dentro_ventana;
                pix_s <= w[15:8];
            end else if (!val_s && !sof_s) begin
                // Calcular el gradiente (máximo menos mínimo)
                reg [7:0] max_pix, min_pix;
                max_pix = ventana[0][15:8];
                min_pix = ventana[0][15:8];
                for (integer i = 1; i < N; i = i + 1) begin
                    if (ventana[i][15:8] > max_pix)
                        max_pix = ventana[i][15:8];
                    else if (ventana[i][15:8] < min_pix)
                        min_pix = ventana[i][15:8];
                end
                pix_s <= max_pix - min_pix;
            end else if (!val_s) begin
                // Mantener los valores del gradiente para el siguiente ciclo
                val_s <= 0;
                sof_s <= 0;
                dentro <= 0;
                pix_s <= 8'd0;
            end else begin
                // Mantener los valores de salida
                val_s <= val_s;
                sof_s <= sof_s;
                dentro <= dentro_ventana;
                pix_s <= pix_s;
            end
        end
    end
endmodule
