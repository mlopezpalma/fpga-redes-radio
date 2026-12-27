module convolucion #(
    parameter ANCHO = 160,
    parameter BPP = 8
) (
    input clk,
    input rst,
    input val_e,
    input sof_e,
    input [BPP - 1:0] pix_e,
    output reg val_s,
    output reg sof_s,
    output reg dentro,
    output [9*BPP - 1:0] ventana,
    output [7:0] k0, k1, k2, k3, k4, k5, k6, k7, k8,
    output [3:0] desp,
    output [BPP - 1:0] sesgo,
    output reg pix_s
);

// Módulo ventana3x3 ya implementado
ventana3x3 #(.ANCHO(ANCHO), .BPP(BPP)) u_ventana (
    .clk(clk),
    .rst(rst),
    .val_e(val_e),
    .sof_e(sof_e),
    .pix_e(pix_e),
    .salida(dentro, ventana)
);

// Registros para almacenar los valores de la ventana
reg [BPP - 1:0] w[9];

// Registros para almacenar las sumas parciales
reg [15*BPP + BPP - 1:0] suma;

// Comenzamos a procesar la imagen cuando val_e es activo
always @(posedge clk) begin
    if (rst) begin
        // Reiniciamos los registros
        dentro <= 0;
        ventana <= 'b0;
        k0 <= 'b0;
        k1 <= 'b0;
        k2 <= 'b0;
        k3 <= 'b0;
        k4 <= 'b0;
        k5 <= 'b0;
        k6 <= 'b0;
        k7 <= 'b0;
        k8 <= 'b0;
        desp <= 0;
        sesgo <= 0;
    end else if (val_e) begin
        // Actualizamos la ventana y los registros de suma
        w[0] <= ventana[BPP - 1:0];
        w[1] <= ventana[(BPP * 2) - 1:BPP];
        w[2] <= ventana[(BPP * 3) - 1:(BPP * 2)];
        w[3] <= ventana[(BPP * 4) - 1:(BPP * 3)];
        w[4] <= ventana[(BPP * 5) - 1:(BPP * 4)];
        w[5] <= ventana[(BPP * 6) - 1:(BPP * 5)];
        w[6] <= ventana[(BPP * 7) - 1:(BPP * 6)];
        w[7] <= ventana[(BPP * 8) - 1:(BPP * 7)];
        w[8] <= ventana[(BPP * 9) - 1:(BPP * 8)];

        suma[BPP + BPP - 1:0] <= 'b0;
        for (int i = 0; i < 9; i++) begin
            suma[i*BPP + BPP - 1:i*BPP] <= k{i} * w{i};
        end

        // Calculamos la suma final y el valor de salida
        if (dentro) begin
            pix_s <= ((suma[15:BPP] + 2^(desp-1)) >>> desp) + sesgo;
        end else begin
            pix_s <= 'b0;
        end
    end
end

// Sincronizamos la salida con el reloj
always @(posedge clk) begin
    if (rst) begin
        val_s <= 0;
        sof_s <= 0;
    end else if (val_e && dentro) begin
        val_s <= pix_s[BPP - 1:0];
        sof_s <= sof_e;
    end
end

// Calculo de la suma y el valor de salida en cada ciclo
always @(posedge clk) begin
    if (dentro) begin
        // Calculamos la suma final y el valor de salida
        pix_s <= ((suma[15:BPP] + 2^(desp-1)) >>> desp) + sesgo;
    end else begin
        pix_s <= 'b0;
    end
end

// Calculo de los valores de k
always @(posedge clk) begin
    if (rst) begin
        k0 <= 'b0;
        k1 <= 'b0;
        k2 <= 'b0;
        k3 <= 'b0;
        k4 <= 'b0;
        k5 <= 'b0;
        k6 <= 'b0;
        k7 <= 'b0;
        k8 <= 'b0;
    end else if (val_e) begin
        // Calculamos los valores de k
        k0 <= 8'd1;
        k1 <= 8'd2;
        k2 <= 8'd1;
        k3 <= 8'd2;
        k4 <= 8'd4;
        k5 <= 8'd2;
        k6 <= 8'd1;
        k7 <= 8'd2;
        k8 <= 8'd1;
    end
end

endmodule
