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
    parameter N = 9;
    reg [2*BPP-1:0] ventana[N-1:0];
    wire [2*BPP-1:0] w;
    wire dentro_ventana;

    // Ajustar la definición del módulo para que coincida con los bits esperados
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
            pix_s <= 0;
        end else if (val_e) begin
            ventana[8] <= w; // Actualiza la ventana con el nuevo píxel
            if (sof_e) begin
                val_s <= 1;
                sof_s <= 1;
                dentro <= dentro_ventana;
                pix_s <= w[BPP-1:BPP]; // Tomar los BPP bits centrales del vector de 2*BPP bits
            end else if (!val_s && !sof_s) begin
                // Calcular el gradiente (máximo menos mínimo)
                reg [BPP-1:0] max_pix, min_pix;
                max_pix = ventana[0][2*BPP-1:BPP];
                min_pix = ventana[0][2*BPP-1:BPP];
                for (integer i = 1; i < N; i = i + 1) begin
                    if (ventana[i][2*BPP-1:BPP] > max_pix)
                        max_pix = ventana[i][2*BPP-1:BPP];
                    else if (ventana[i][2*BPP-1:BPP] < min_pix)
                        min_pix = ventana[i][2*BPP-1:BPP];
                end
                pix_s <= max_pix - min_pix;
            end else if (!val_s) begin
                // Mantener los valores del gradiente para el siguiente ciclo
                val_s <= 0;
                sof_s <= 0;
                dentro <= 0;
                pix_s <= 0;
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
