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
    output reg sof_s,
    output reg dentro,
    output reg [(3*BPP+2:BPP)*9-1 : (3*BPP-1)*9]
    ventana
);

reg [BPP*2-1:0] memoria[ANCHO-1:0];
reg [BPP*2-1:0] w_ant;

always @(posedge clk) begin
    if (rst) begin
        val_s <= 0;
        sof_s <= 0;
        dentro <= 0;
        ventana <= {9{1'b0}};
        w_ant <= {BPP*2{1'b0}};
    end else if (!val_e || sof_e) begin
        memoria[ANCHO-1] <= memoria[ANCHO-2];
        for (int i = ANCHO-3; i >= 0; i--) begin
            memoria[i+1] <= memoria[i];
        end
        w_ant <= {BPP*2{1'b0}};
    end else if (!w_ant[BPP*2-1]) begin
        w_ant <= memoria[ANCHO-1][BPP*2-1:BPP*2-BPP];
    end else begin
        val_s <= 1;
        sof_s <= (sof_e && w_ant[BPP*2-1] == 0);
        dentro <= (w_ant[BPP*2-1] != 0 && w_ant[BPP*2-BPP] != 0);

        for (int i = 0; i < 9; i++) begin
            case(i)
                3'b000: ventana[8*BPP+7:BPP] <= w_ant[BPP*2-1:BPP];
                3'b001: ventana[6*BPP+7:BPP] <= w_ant[BPP*2-BPP:BPP];
                3'b010: ventana[4*BPP+7:BPP] <= {w_ant[BPP*2-1], 8'b0};
                3'b011: ventana[2*BPP+7:BPP] <= {w_ant[BPP*2-BPP], 8'b0};
                3'b100: ventana[0*BPP+7:BPP] <= {w_ant[BPP*2-1], 8'b0};
                default: begin
                    integer r, c;
                    r = (i / 3) % 3;
                    c = i % 3;
                    ventana[(3*r+c)*BPP+BPP-1:(3*r+c)*BPP] <= w_ant[((3*r+c)*BPP+2):(3*r+c)*BPP];
                end
            endcase
        end
    end

endmodule
