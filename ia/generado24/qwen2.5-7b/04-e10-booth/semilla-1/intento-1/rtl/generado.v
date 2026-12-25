module booth #(parameter W = 16) (input wire clk, input wire rst, input wire inicio, input wire [W-1:0] a, input wire [W-1:0] b, output reg listo, output reg signed [2*W-1:0] p);
    parameter CICLOS = W / 2;
    reg signed [W-1:0] accu;
    reg signed [W-1:0] shifter_b;
    reg [2:0] digitos_b;
    integer i;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            listo <= 0;
            p <= 0;
            accu <= 0;
            shifter_b <= 0;
            for (i = 0; i < W / 2; i = i + 1) begin
                digitos_b[i] <= 0;
            end
        end else if (inicio) begin
            listo <= 0;
            p <= 0;
            accu <= 0;
            shifter_b <= {b, 1'b0};
            for (i = 0; i < W / 2; i = i + 1) begin
                digitos_b[i] <= 0;
            end
        end else if (~listo) begin
            case (digitos_b)
                3'd0: accu <= accu + {a, 2'b0};
                3'd1: accu <= accu - a;
                3'd2: accu <= accu - {a, 2'b0};
                3'd3: accu <= accu + 2*a;
            endcase
            shifter_b <= shifter_b >> 2;
            if (shifter_b[1:0] == 3'b00) begin
                listo <= 1;
            end else begin
                for (i = 0; i < W / 2; i = i + 1) begin
                    digitos_b[i] <= shifter_b[(W-1+2*i):W+i];
                end
            end
        end
    end

endmodule
