module neurona_gamma #(parameter N=16, parameter BT=10)
    (input clk, input rst, input ent_val, input pri, input ult, input [N-1:0] x, input [N-1:0] w, input [BT-1:0] umbral, output reg val_sal, output h, output [BT-1:0] cuenta);
    reg [N-1:0] count_reg;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            count_reg <= 0;
            val_sal <= 0;
            h <= 0;
            cuenta <= 0;
        end else if (ent_val) begin
            reg [N-1:0] pc;
            for (int i = 0; i < N; i = i + 1) begin
                pc[i] = x[i] ^ w[i];
            end
            count_reg <= {count_reg[N-2:0], popcount(pc)};
        end else if (pri && ult) begin
            reg neg;
            if (ult) neg = 1'b0; else neg = 1'b1;
            if (neg) begin
                val_sal <= (count_reg >= umbral);
            end else begin
                val_sal <= (count_reg <= umbral);
            end
            h <= val_sal;
        end
    end
endmodule
