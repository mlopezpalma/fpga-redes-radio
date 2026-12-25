module booth #(parameter W = 16) (input wire clk, input wire rst, input wire inicio, input wire [W-1:0] a, input wire [W-1:0] b, output reg listo, output reg signed [2*W-1:0] p);
    parameter CICLOS = W / 2;
    reg signed [W-1:0] accu;
    reg signed [W-1:0] shifter_b;
    reg [2:0] digitos_b [CICLOS-1:0];
    integer i;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            listo <= 0;
            p <= 0;
            accu <= 0;
            shifter_b <= 0;
            for (i = 0; i < CICLOS; i = i + 1) begin
                digitos_b[i] <= 0;
            end
        end else if (inicio) begin
            listo <= 0;
            p <= 0;
            accu <= 0;
            shifter_b <= {b, 2'b0};
            for (i = 0; i < CICLOS; i = i + 1) begin
                digitos_b[i] <= 0;
            end
        end else if (~listo) begin
            case (digitos_b[0])
                3'd0: accu <= accu + {a, 2'b0};
                3'd1: accu <= accu - a;
                3'd2: accu <= accu - {a, 2'b0};
                3'd3: accu <= accu + 2*a;
            endcase
            shifter_b <= shifter_b >> 2;
            
            if (shifter_b[1:0] == 3'b00) begin
                listo <= 1;
                p <= accu;
            end else begin
                for (i = 0; i < CICLOS-1; i = i + 1) begin
                    digitos_b[i] <= digitos_b[i+1];
                end
                if (shifter_b[2:0] == 3'b000) begin
                    digitos_b[CICLOS-1] <= shifter_b[5:4];
                end else if (shifter_b[2:0] == 3'b001) begin
                    digitos_b[CICLOS-1] <= shifter_b[7:6];
                end else if (shifter_b[2:0] == 3'b010) begin
                    digitos_b[CICLOS-1] <= shifter_b[9:8];
                end else if (shifter_b[2:0] == 3'b011) begin
                    digitos_b[CICLOS-1] <= shifter_b[11:10];
                end else if (shifter_b[2:0] == 3'b100) begin
                    digitos_b[CICLOS-1] <= shifter_b[13:12];
                end else if (shifter_b[2:0] == 3'b101) begin
                    digitos_b[CICLOS-1] <= shifter_b[15:14];
                end
            end
        end
    end

endmodule
