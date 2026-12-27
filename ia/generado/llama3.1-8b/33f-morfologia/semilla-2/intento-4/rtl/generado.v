module morfologia #(
    parameter ANCHO = 160,
    parameter BPP = 8
) (
    input clk,
    input rst,
    input val_e,
    input sof_e,
    input [BPP-1:0] pix_e,
    output val_s,
    output sof_s,
    output reg [9*BPP-1:0] ventana,
    output reg [BPP-1:0] umbral,
    output reg [1:0] modo,
    output reg [BPP-1:0] pix_s
);

reg [2*BPP-1:0] w;
reg [9*BPP-1:0] ventana_reg;

always @(posedge clk) begin
    if (rst) begin
        modo <= 0;
        umbral <= 8'd127;
    end else if (val_e) begin
        for (int i = 0; i < 9; i++) begin
            w[i*BPP+:BPP] <= pix_e[(i&BPP-1):0];
        end
    end else if (sof_e) begin
        modo <= modo + 1'b1;
    end
end

wire [BPP-1:0] res;

always @(posedge clk) begin
    case (modo)
        EROSION: res <= {w[7], w[6], w[5], w[4], w[3], w[2], w[1], w[0]};
        DILATACION: res <= |{w[7], w[6], w[5], w[4], w[3], w[2], w[1], w[0]};
        default: res <= w[4];
    endcase
end

always @(posedge clk) begin
    if (val_e && !rst) begin
        pix_s <= (res == 8'b1) ? (1 << BPP) - 1 : 0;
    end
end

ventana3x3 #(.ANCHO(ANCHO), .BPP(BPP)) ventana_33a (
    .clk(clk),
    .rst(rst),
    .val_e(val_e),
    .sof_e(sof_e),
    .pix_e(pix_e),
    .salida(ventana_reg)
);

always @(posedge clk) begin
    if (val_e && !rst) begin
        ventana <= ventana_reg;
    end
end

initial begin
    umbral = 8'd127;
end

endmodule
