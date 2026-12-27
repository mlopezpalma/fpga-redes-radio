module morfologia #(
    parameter ANCHO = 160,
    parameter BPP = 8
) (
    input clk, rst,
    input val_e, sof_e,
    input [BPP-1:0] pix_e,
    output val_s, sof_s,
    output reg dentro,
    output [9*BPP-1:0] ventana,
    output [BPP-1:0] umbral,
    output [1:0] modo,
    output [BPP-1:0] pix_s
);

reg [BPP-1:0] w[9];
reg [BPP-1:0] b[9];

wire [BPP-1:0] resultado;

assign ventana = {w[7], w[6], w[5], w[4], w[3], w[2], w[1], w[0]};
assign umbral = pix_e;
assign modo = 3'b000; // modo 0 o 3 es el píxel central

always @(posedge clk) begin
    if (rst) begin
        dentro <= 1'b0;
        for (int i = 0; i < 9; i++) begin
            w[i] <= 0;
            b[i] <= 0;
        end
    end else if (val_e) begin
        dentro <= 1'b0;
        for (int i = 0; i < 9; i++) begin
            w[i] <= ventana[i*BPP+:BPP];
        end
        case (modo)
            EROSION: begin
                for (int i = 0; i < 9; i++) begin
                    b[i] <= w[i] > umbral;
                end
                resultado <= 1'b1;
                for (int i = 0; i < 9; i++) begin
                    resultado <= resultado & b[i];
                end
            end
            DILATACION: begin
                for (int i = 0; i < 9; i++) begin
                    b[i] <= w[i] > umbral;
                end
                resultado <= 1'b0;
                for (int i = 0; i < 9; i++) begin
                    resultado <= resultado | b[i];
                end
            end
            UMBRAL: begin
                for (int i = 0; i < 9; i++) begin
                    b[i] <= w[i] > umbral;
                end
                resultado <= b[4];
            end
        endcase
        if (resultado) dentro <= 1'b1;
    end
end

always @(posedge clk) begin
    if (rst) begin
        pix_s <= 0;
    end else if (val_e) begin
        case (modo)
            EROSION: begin
                for (int i = 0; i < 9; i++) begin
                    if (w[i] > umbral) pix_s <= (1 << BPP) - 1;
                end
            end
            DILATACION: begin
                for (int i = 0; i < 9; i++) begin
                    if (w[i] > umbral) pix_s <= (1 << BPP) - 1;
                end
            end
            UMBRAL: begin
                if (w[4] > umbral) pix_s <= (1 << BPP) - 1;
            end
        endcase
    end
end

always @(posedge clk) begin
    if (rst) begin
        sof_s <= 1'b0;
    end else if (sof_e) begin
        sof_s <= dentro & resultado;
    end
end

assign val_s = dentro;

endmodule
