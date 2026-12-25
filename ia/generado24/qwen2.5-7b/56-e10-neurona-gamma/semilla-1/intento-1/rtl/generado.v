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
    reg [N-1:0] aux;
    integer i, pc;

    always @(posedge clk or posedge rst) begin
        if (rst)
            cuenta <= 0;
        else if (ent_val)
            for (i = 0; i < N; i = i + 1)
                if ((x[i]^w[i]) == 0)
                    pc = pc + 1;
            aux <= pc;
    end

    always @(posedge clk or posedge rst) begin
        if (rst)
            val_sal, h, cuenta <= 0;
        else if (pri)
            val_sal, h, cuenta <= 0;
        else if (ult)
            if (!neg)
                h = aux >= umbral;
            else
                h = aux <= umbral;
    end

endmodule
