module morfologia #(
    parameter ANCHO = 160,
    parameter BPP = 8
) (
    input wire clk,
    input wire rst,
    input wire val_e,
    input wire sof_e,
    input wire [BPP-1:0] pix_e,
    output reg val_s,
    output reg sof_s,
    output reg [9*BPP-1:0] ventana,
    output reg dentro
);

reg [3*BPP-1:0] w[8:0];
reg [BPP-1:0] b[8:0];

assign dentro = (4 <= ANCHO) && (ANCHO < 5 + 2*BPP - 1);

always @(posedge clk)
begin
    if (rst)
        begin
            val_s = 0;
            sof_s = 0;
            ventana = 'b0;
            dentro = 0;
        end
    else
        begin
            if (val_e)
                begin
                    for (int i = 0; i < 9; i++)
                        w[i] = {'b0};
                    ventana[4*BPP - 1:0] = {pix_e[BPP-1:BPP], pix_e[BPP-2:BPP-1]};
                    dentro = 1;
                end
            else if (sof_e)
                sof_s = 1;
        end
end

for (int i = 0; i < 9; i++)
    begin : ventana3x3_i
        ventana3x3 #(.ANCHO(ANCHO), .BPP(BPP)) ventana_3x3 (
            .clk(clk),
            .rst(rst),
            .val_e(val_e),
            .sof_e(sof_e),
            .pix_e(pix_e[BPP-1:BPP-i]),
            .umbral(pix_e[i*BPP +: BPP]),
            .modo(0),
            .val_s(val_s),
            .sof_s(sof_s),
            .dentro(dentro),
            .ventana(ventana)
        );
    end

always @(posedge clk)
begin
    if (rst || sof_e)
        begin
            for (int i = 0; i < 9; i++)
                b[i] = 'b0;
        end
    else
        begin
            if (val_e)
                begin
                    for (int i = 0; i < 9; i++)
                        b[i] = w[i] > pix_e[BPP-1:BPP-i];
                end
        end
end

always @(posedge clk)
begin
    if (rst || sof_e)
        val_s = 0;
    else
        begin
            casez ({modo[1:0]})
                2'b01 : val_s = |b[BPP-1:BPP];
                2'b10 : val_s = &b[BPP-1:BPP];
                default : val_s = b[4*BPP - 1:BPP +: BPP];
            endcase
        end
end

endmodule
