module vad #(parameter UMBRAL=550, parameter H=4) (input clk, input rst, input val, input [3:0] b, input [7:0] l, output reg val_sal, output reg voz, output reg [11:0] s);
    reg [15:0] sum;
    wire [15:0] new_sum = {sum[14:0], l};
    reg cnt;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sum <= 0;
            cnt <= H;
            voz <= 0;
            val_sal <= 0;
        end else if (val && b == 15) begin
            sum <= new_sum;
            if (sum > UMBRAL) begin
                cnt <= H;
                voz <= 1;
                val_sal <= 0;
            end else begin
                voz <= 0;
                val_sal <= 0;
            end
        end else if (b < 15) begin
            sum <= new_sum;
            if (voz && cnt > 0) begin
                cnt <= cnt - 1;
                val_sal <= 1;
            end else begin
                val_sal <= 0;
            end
        end else if (b == 15) begin
            if (cnt == 0) begin
                voz <= 0;
                val_sal <= 0;
            end else begin
                cnt <= cnt - 1;
                val_sal <= 1;
            end
        end
    end

    assign s = sum;
endmodule
