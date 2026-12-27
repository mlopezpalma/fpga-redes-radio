module convolucion #(parameter ANCHO=160, parameter BPP=8) (
    input wire clk,
    input wire rst,
    input wire val_e,
    input wire sof_e,
    input wire [BPP-1:0] pix_e,
    output reg val_s,
    output reg sof_s,
    output reg dentro,
    output reg [9*BPP-1:0] ventana,
    input wire k0, k1, k2, k3, k4, k5, k6, k7, k8,
    input wire [3:0] desp,
    input wire [BPP-1:0] sesgo,
    output reg [BPP-1:0] pix_s
);

    // Ventana 3x3 programable
    window3x3 #(.ANCHO(ANCHO), .BPP(BPP)) ventana3x3 (
        .clk(clk),
        .rst(rst),
        .val_e(val_e),
        .sof_e(sof_e),
        .pix_e(pix_e),
        .val_s(val_s),
        .sof_s(sof_s),
        .dentro(dentro),
        .ventana(ventana)
    );

    // Variables internas
    reg [23:0] suma;
    reg dentro_ant;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            val_s <= 0;
            sof_s <= 0;
            dentro <= 0;
            pix_s <= 0;
            dentro_ant <= 0;
            suma <= 0;
        end else begin
            // Valores de la ventana en el momento actual
            reg [7:0] w[9];
            for (integer i = 0; i < 9; i++) begin
                w[i] <= ventana[i*BPP +: BPP];
            end

            if (val_e) begin
                // Calcular la suma ponderada de los píxeles en la ventana
                suma <= k0 * w[3*0 + 0] + k1 * w[3*0 + 1] + k2 * w[3*0 + 2] +
                       k3 * w[3*1 + 0] + k4 * w[3*1 + 1] + k5 * w[3*1 + 2] +
                       k6 * w[3*2 + 0] + k7 * w[3*2 + 1] + k8 * w[3*2 + 2];

                if (dentro) begin
                    // Calcular el píxel saliente
                    pix_s <= ((suma + 2**(desp-1)) >> desp) + sesgo;
                    if (dentro_ant == 0 && dentro == 1) begin
                        sof_s <= 1;
                    end else begin
                        sof_s <= 0;
                    end
                end else begin
                    pix_s <= 0;
                    sof_s <= 0;
                end

                // Marca que la ventana ha entrado completamente en la imagen
                if (dentro_ant == 0 && dentro == 1) begin
                    val_s <= 1;
                end else if (dentro_ant == 1 && dentro == 0) begin
                    val_s <= 0;
                end

                // Mantener el estado de entrada anterior
                dentro_ant <= dentro;
            end
        end
    end

endmodule
