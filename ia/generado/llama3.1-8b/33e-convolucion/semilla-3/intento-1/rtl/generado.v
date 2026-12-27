module convolucion #(
    parameter ANCHO = 160,
    parameter BPP   = 8
) (
    input  logic clk,
    input  logic rst,
    input  logic val_e,
    input  logic sof_e,
    input  [BPP-1:0] pix_e,
    output logic val_s,
    output logic sof_s,
    output logic dentro,
    output [9*BPP-1:0] ventana,
    output logic signed [7:0] k0, k1, k2, k3, k4, k5, k6, k7, k8,
    output logic [3:0] desp,
    output [BPP-1:0] sesgo,
    output logic val_s,
    output logic sof_s,
    output [BPP-1:0] pix_s
);

// Registros de la ventana
reg signed [9*BPP-1:0] ventana_reg;
reg signed [7:0] k0_reg, k1_reg, k2_reg, k3_reg, k4_reg, k5_reg, k6_reg, k7_reg, k8_reg;
reg [3:0] desp_reg;

// Registros de la salida
reg logic dentro_reg;
reg logic signed [BPP-1:0] pix_s_reg;

always @(posedge clk) begin
    if (rst) begin
        ventana_reg <= 0;
        k0_reg <= 0;
        k1_reg <= 0;
        k2_reg <= 0;
        k3_reg <= 0;
        k4_reg <= 0;
        k5_reg <= 0;
        k6_reg <= 0;
        k7_reg <= 0;
        k8_reg <= 0;
        desp_reg <= 0;
        dentro_reg <= 0;
        pix_s_reg <= 0;
    end else begin
        if (val_e) begin
            ventana_reg <= ventana;
            k0_reg <= k0;
            k1_reg <= k1;
            k2_reg <= k2;
            k3_reg <= k3;
            k4_reg <= k4;
            k5_reg <= k5;
            k6_reg <= k6;
            k7_reg <= k7;
            k8_reg <= k8;
            desp_reg <= desp;
        end
    end
end

// Ventana actualizada 2 ciclos después de val_e
always @(posedge clk) begin
    if (rst) begin
        dentro <= 0;
        ventana <= 0;
    end else begin
        if (val_e) begin
            dentro <= ((pix_e[ANCHO-1:0] == 0) && (pix_e[2*ANCHO-1:ANCHO] == 0));
            ventana <= ventana_reg;
        end
    end
end

// Calculo de la suma
always @(posedge clk) begin
    if (rst) begin
        pix_s <= 0;
    end else begin
        if (val_e) begin
            logic signed [9*BPP-1:0] w;
            for (int i = 0; i < 9; i++) begin
                w[i*BPP +: BPP] = ventana_reg[i*BPP +: BPP];
            end
            logic signed [7:0] suma;
            for (int i = 0; i < 9; i++) begin
                suma <= suma + k{i}[7:0]*w[i];
            end
            pix_s <= ((suma >> desp_reg) + sesgo);
        end
    end
end

// Saturación y redondeo
always @(posedge clk) begin
    if (rst) begin
        val_s <= 0;
        sof_s <= 0;
        pix_s <= 0;
    end else begin
        if (val_e) begin
            logic signed [BPP-1:0] sat;
            sat <= $signed(pix_s);
            val_s <= (sat[0]);
            sof_s <= (sat[BPP-1]);
            pix_s <= sat;
        end
    end
end

// Registros de salida
always @(posedge clk) begin
    if (rst) begin
        dentro_reg <= 0;
        pix_s_reg <= 0;
    end else begin
        if (val_e) begin
            dentro_reg <= dentro;
            pix_s_reg <= pix_s;
        end
    end
end

// Salidas de la convolución
assign val_s = val_s | sof_s;
assign sof_s = sof_s;
assign dentro = dentro_reg;
assign ventana = ventana_reg;
assign k0 = $signed(k0_reg);
assign k1 = $signed(k1_reg);
assign k2 = $signed(k2_reg);
assign k3 = $signed(k3_reg);
assign k4 = $signed(k4_reg);
assign k5 = $signed(k5_reg);
assign k6 = $signed(k6_reg);
assign k7 = $signed(k7_reg);
assign k8 = $signed(k8_reg);
assign desp = desp_reg;
assign sesgo = pix_s_reg[BPP-1:0];
assign pix_s = (dentro) ? 0 : pix_s_reg;

endmodule
