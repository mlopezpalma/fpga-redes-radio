module ventana3x3 #(
    parameter ANCHO = 160,
    parameter BPP = 8
)(
    input clk,
    input rst,
    input val_e,
    input sof_e,
    input [BPP-1:0] pix_e,
    output reg val_s,
    output sof_s,
    output dentro,
    output reg [(3*BPP+2:BPP)*9-1 : (3*BPP-1)*9]
    ventana
);

reg [BPP*2-1:0] memoria[ANCHO-1:0];
reg [BPP*2-1:0] w[2:0]; // 3 ventanas de 2 líneas cada una
reg [BPP*2-1:0] w_ant;
reg dentro_prev;

always @(posedge clk) begin
    if (rst) begin
        val_s <= 0;
        sof_s <= 0;
        dentro <= 0;
        ventana <= {9{1'b0}};
    end else if (!val_e || sof_e) begin
        w_ant <= w[2];
        memoria[ANCHO-1] <= memoria[ANCHO-2];
        for (int i = ANCHO-3; i >= 0; i--) begin
            memoria[i+1] <= memoria[i];
        end
    end else if (!dentro_prev) begin
        w[2] <= memoria[ANCHO-1][BPP*2-1:BPP*2-BPP];
        w[1] <= memoria[ANCHO-2][BPP*2-1:BPP*2-BPP];
        w[0] <= memoria[ANCHO-3][BPP*2-1:BPP*2-BPP];
    end else begin
        val_s <= 1;
        sof_s <= (sof_e && w_ant[BPP*2-1] == 0);
        dentro <= (w_ant[BPP*2-1] != 0 && w[2][BPP-1] != 0 && w[2][BPP*2-BPP] != 0);
        ventana <= {9{1'b0}};
        for (int i = 0; i < 3; i++) begin
            if ((w[i][BPP*2-1:BPP*2-BPP] >= BPP) && (i == 2)) begin
                w_ant[BPP*2-1] <= 0;
                w_ant[BPP*2-BPP] <= 0;
                ventana[(3*i+BPP)*BPP+:(BPP)] <= w[i][BPP*2-1:BPP];
            end else if (w[i][BPP*2-1:BPP*2-BPP] >= BPP) begin
                w_ant[BPP*2-1] <= 0;
                w_ant[BPP*2-BPP] <= w[i][BPP*2-BPP];
                ventana[(3*i+BPP)*BPP+:(BPP)] <= w[i][BPP*2-1:BPP];
            end else begin
                w_ant[BPP*2-1] <= 0;
                w_ant[BPP*2-BPP] <= 0;
                ventana[(3*i+BPP)*BPP+:(BPP)] <= {w[i][BPP*2-1], 8'b0};
            end
        end
    end

always @(posedge clk) begin
    if (!val_e || sof_e) begin
        w_ant[BPP*2-1] <= 0;
        w_ant[BPP*2-BPP] <= 0;
    end else begin
        w_ant[BPP*2-1] <= memoria[ANCHO-1][BPP*2-1];
        w_ant[BPP*2-BPP] <= memoria[ANCHO-1][BPP*2-BPP];
    end
end

always @(posedge clk) begin
    dentro_prev <= dentro;
end

endmodule
