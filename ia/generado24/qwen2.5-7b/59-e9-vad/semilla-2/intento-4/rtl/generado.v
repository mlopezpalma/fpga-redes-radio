module vad #(parameter UMBRAL=550, parameter H=4) (input clk, input rst, input val, input [3:0] b, input [7:0] l, output reg val_sal, output reg voz, output reg [11:0] s);
    reg [15:0] sum;
    reg [2:0] cnt;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sum <= 0;
            cnt <= 0;
            voz <= 0;
            val_sal <= 0;
        end else if (val) begin
            case (b)
                4'b0000: sum[3] <= l;
                4'b0001: sum[2] <= l;
                4'b0010: sum[1] <= l;
                4'b0011: sum[0] <= l;
                4'b0100: s[11:3] <= {8{sum[3]}};
                4'b0101: s[7:4] <= {4{sum[2]}};
                4'b0110: s[3:0] <= {4{sum[1]}};
                4'b0111: s[11:8] <= l;
                4'b1000: s[7:0] <= sum;
            endcase
        end else begin
            sum <= 0;
            cnt <= 0;
            voz <= 0;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cnt <= 0;
        end else if ((s > UMBRAL && cnt != H)) begin
            cnt <= cnt + 1;
        end else if (cnt == H) begin
            cnt <= 0;
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            val_sal <= 0;
            voz <= 0;
        end else if ((s > UMBRAL && cnt != 0)) begin
            val_sal <= 1;
            voz <= 1;
        end else if (cnt == H) begin
            voz <= 1;
            val_sal <= 1;
        end else begin
            val_sal <= 0;
            voz <= 0;
        end
    end
endmodule
