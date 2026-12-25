module neurona_pot2 #(parameter BX=8, parameter BW=8, parameter NLOG=8, parameter WA=BX+BW+NLOG+1)(input clk, input rst, input val, input primero, input ultimo, input [BX-1:0] x, input signed [BW-1:0] w, input signed [WA-1:0] sesgo, input [5:0] desp, output reg [BX-1:0] y, output reg val_sal);
    reg [WA-1:0] acc;
    reg [NLOG-1:0] nlog;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            acc <= 0;
            nlog <= 0;
            y <= 0;
            val_sal <= 0;
        end else if (val & primero & ~ultimo) begin
            acc <= sesgo + {NLOG{1'b0}} + {{BW{1'b0}}, w} * x;
            nlog <= desp - 1;
            val_sal <= 0;
        end else if (~primero & ultimo) begin
            reg [WA-1:0] t;
            t = acc >> nlog;
            y <= {BX{1'b0}} + (t + 1) >> 1;
            val_sal <= 1;
        end
    end
endmodule
