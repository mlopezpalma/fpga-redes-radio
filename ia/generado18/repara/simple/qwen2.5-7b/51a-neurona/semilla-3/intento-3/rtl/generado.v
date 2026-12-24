module neurona #(parameter BX=8, parameter BW=8, parameter NLOG=8, parameter BM=16, parameter WA=BX+BW+NLOG+1) (
    input wire clk,
    input wire rst,
    input wire val,
    input wire primero,
    input wire ultimo,
    input wire [7:0] x,
    input wire [15:0] w,
    input wire [7:0] sesgo,
    output reg y,
    output reg val_sal
);

reg [WA-1:0] acc;
reg [BM-1:0] m0;
reg [6:0] desp;
reg [7:0] s1[4:0];
reg [WA-1:0] prod;
reg [7:0] t;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        acc <= 0;
        m0 <= 1 << 15;
        desp <= 18;
        s1[0] <= 0; s1[1] <= 0; s1[2] <= 0; s1[3] <= 0; s1[4] <= 0;
        prod <= 0;
        t <= 0;
    end else begin
        if (rst) begin
            acc <= 0;
            m0 <= 1 << 15;
            desp <= 18;
            s1[0] <= 0; s1[1] <= 0; s1[2] <= 0; s1[3] <= 0; s1[4] <= 0;
            prod <= 0;
            t <= 0;
        end else if (val) begin
            case (s1[4])
                0: begin
                    acc <= sesgo + x * w;
                    s1[0] <= 1; s1[1] <= 0; s1[2] <= 0; s1[3] <= 0; s1[4] <= 1;
                end
                1: begin
                    acc <= acc + x * w;
                    s1[0] <= 0; s1[1] <= 0; s1[2] <= 0; s1[3] <= 0; s1[4] <= 1;
                end
                2: prod <= acc * m0;
                3: begin
                    t <= prod >> (desp - 1);
                    y <= {t, 1'b0} >> 1;
                    if (y < 2**BX) y = 0; else y = 2**BX - 1;
                    s1[0] <= 0; s1[1] <= 0; s1[2] <= 0; s1[3] <= 0; s1[4] <= 0;
                end
            endcase
        end else if (primero) begin
            val_sal <= 1;
        end else if (ultimo) begin
            val_sal <= 0;
        end
    end
end

endmodule
