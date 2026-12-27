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
    reg [9*BPP-1:0] ventana_reg;
    reg dentro_reg;
    reg [2*ANCHO+BPP-1:0] suma_reg;
    
    // Ventana 3x3 programable
    window3x3 #(.ANCHO(ANCHO), .BPP(BPP)) u_window (
        .clk(clk),
        .rst(rst),
        .val_e(val_e),
        .sof_e(sof_e),
        .pix_e(pix_e),
        .val_s(ventana_reg[9*BPP-1:8*BPP]),
        .sof_s(),
        .dentro(dentro_reg),
        .ventana(ventana_reg[BPP-1:0])
    );
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            val_s <= 0;
            sof_s <= 0;
            dentro <= 0;
            ventana <= 0;
            pix_s <= 0;
            suma_reg <= 0;
        end else if (val_e) begin
            // Calcular la suma ponderada de los píxeles en la ventana
            for (integer i = 0; i < 9; i = i + 1) begin
                suma_reg[i*BPP +: BPP] <= k{i} * ventana_reg[i*BPP +: BPP];
            end
            
            // Sumar todas las contribuciones
            suma_reg[2*ANCHO+BPP-1:0] <= {suma_reg[BPP-1:0], sum(suma_reg)};
            
            // Calcular el píxel saliente
            if (dentro_reg) begin
                pix_s <= ((suma_reg >> desp) + sesgo)[BPP-1:0];
            end else begin
                pix_s <= 0;
            end
            
            val_s <= 1;
            sof_s <= sof_e;
        end else begin
            val_s <= 0;
            sof_s <= 0;
        end
    end
    
endmodule
