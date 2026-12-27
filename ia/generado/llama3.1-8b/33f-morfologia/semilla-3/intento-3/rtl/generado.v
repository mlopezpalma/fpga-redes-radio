module ventana3x3 #(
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
    output reg dentro,
    output reg [9*BPP-1:0] ventana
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
        end
    else
        begin
            if (val_e)
                begin
                    for (int i = 0; i < 9; i++)
                        w[i] = {'b0};
                    ventana[4*BPP - 1:0] = {pix_e[BPP-1:BPP], pix_e[BPP-2:BPP-1]};
                end
            else if (sof_e)
                sof_s = 1;
        end
end

always @(posedge clk)
begin
    for (int i = 0; i < 9; i++)
        begin : ventana3x3_i
            w[i] = ventana[4*BPP - 1 + i*BPP +: BPP];
        end
end

always @(posedge clk)
begin
    if (rst || sof_e)
        val_s = 0;
    else
        begin
            casez ({modo[1:0]})
                2'b01 : val_s = |w[BPP-1:BPP];
                2'b10 : val_s = &w[BPP-1:BPP];
                default : val_s = w[4*BPP - 1:BPP +: BPP];
            endcase
        end
end

assign ventana = {w[8*BPP-1:9*BPP-1], w[7*BPP-1:8*BPP-1], w[6*BPP-1:7*BPP-1],
                  w[5*BPP-1:6*BPP-1], w[4*BPP-1:5*BPP-1], w[3:BPP-1],
                  w[2*BPP-1:3*BPP-1], w[1*BPP-1:2*BPP-1], w[0:BPP-1]};

endmodule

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
    output reg dentro,
    output reg [9*BPP-1:0] ventana
);

reg [3*BPP-1:0] w[8:0];
reg [BPP-1:0] b[8:0];

assign dentro = (4 <= ANCHO) && (ANCHO < 5 + 2*BPP - 1);

always @(posedge clk)
begin
    if (rst || sof_e)
        begin
            val_s = 0;
            sof_s = 0;
        end
    else
        begin
            casez ({modo[1:0]})
                2'b01 : val_s = |b[BPP-1:BPP];
                2'b10 : val_s = &b[BPP-1:BPP];
                default : val_s = b[4*BPP - 1:BPP +: BPP];
            endcase
        end
end

always @(posedge clk)
begin
    if (rst)
        begin
            for (int i = 0; i < 9; i++)
                w[i] = {'b0};
                b[i] = 'b0;
        end
    else
        begin
            if (val_e)
                begin
                    for (int i = 0; i < 9; i++)
                        w[i] = pix_e[BPP-1:BPP-i];
                        b[i] = pix_e[BPP-1:BPP-i];
                end
        end
end

assign ventana = {w[8*BPP-1:9*BPP-1], w[7*BPP-1:8*BPP-1], w[6*BPP-1:7*BPP-1],
                  w[5*BPP-1:6*BPP-1], w[4*BPP-1:5*BPP-1], w[3:BPP-1],
                  w[2*BPP-1:3*BPP-1], w[1*BPP-1:2*BPP-1], w[0:BPP-1]};

endmodule
