module neurona_gamma #(parameter N=16, parameter BT=10)(
    input clk, rst,
    input ent_val, pri, ult, neg,
    input [N-1:0] x,
    input [N-1:0] w,
    input [BT-1:0] umbral,
    output reg val_sal,
    output h,
    output [BT-1:0] cuenta
);
    wire [N-1:0] pc;

    always @(posedge clk or posedge rst) begin
        if (rst)
            for (genvar i = 0; i < N; i = i + 1)
                pc[i] <= 0;
            val_sal, h, cuenta[BT-1:0] <= 0;
        else if (ent_val)
            for (genvar i = 0; i < N; i = i + 1)
                if ((x[i]^w[i]) == 0)
                    pc[i] <= 1;
    end

    always @(posedge clk or posedge rst) begin
        if (rst || pri)
            val_sal, h, cuenta[BT-1:0] <= 0;
        else if (ult)
            if (!neg)
                h <= (pc >= umbral);
            else
                h <= (pc <= umbral);
    end

endmodule
