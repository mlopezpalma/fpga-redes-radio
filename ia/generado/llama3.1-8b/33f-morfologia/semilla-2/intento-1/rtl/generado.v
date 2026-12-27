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
    output [9*BPP-1:0] ventana,
    output dentro,
    output reg [BPP-1:0] umbral,
    output reg [1:0] modo,
    output [BPP-1:0] pix_s
);
    reg [2*BPP-1:0] w;

    always @(posedge clk) begin
        if (rst) begin
            modo <= 0;
            dentro <= 0;
        end else if (val_e) begin
            ventana[9*BPP-1:0] <= 'b0;
            for (int i = 0; i < 9; i++) begin
                w[i*BPP+:BPP] <= pix_e[(i&BPP-1):0];
            end
            dentro <= 1'b1;
        end else if (sof_e) begin
            modo <= modo + 1'b1;
            dentro <= 0;
        end
    end

    reg [BPP-1:0] b;

    always @(posedge clk) begin
        if (val_e && !rst) begin
            for (int i = 0; i < 9; i++) begin
                b[i] <= w[i] > umbral;
            end
        end else if (sof_e) begin
            modo <= modo + 1'b1;
        end
    end

    wire [BPP-1:0] res;

    always @(posedge clk) begin
        case (modo)
            EROSION: res <= {b[7], b[6], b[5], b[4], b[3], b[2], b[1], b[0]};
            DILATACION: res <= |{b[7], b[6], b[5], b[4], b[3], b[2], b[1], b[0]};
            default: res <= b[4];
        endcase
    end

    always @(posedge clk) begin
        if (val_e && !rst) begin
            pix_s <= (res == 8'b1 && dentro) ? (1 << BPP) - 1 : 0;
        end
    end

    ventana3x3 #(.ANCHO(ANCHO), .BPP(BPP)) ventana_33a (
        .clk(clk),
        .rst(rst),
        .val_e(val_e),
        .sof_e(sof_e),
        .pix_e(pix_e),
        .salida(ventana)
    );
endmodule
