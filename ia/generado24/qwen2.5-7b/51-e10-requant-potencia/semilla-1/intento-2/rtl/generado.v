module neurona_pot2 #(parameter BX=8, parameter BW=8, parameter NLOG=8, parameter WA=BX+BW+NLOG+1)(input clk, input rst, input val, input primero, input ultimo, input [BX-1:0] x, input signed [BW-1:0] w, input signed [WA-1:0] sesgo, input [5:0] desp, output reg [BX-1:0] y, output reg val_sal);
    wire [WA-1:0] acc;
    assign acc = sesgo + {{NLOG{1'b0}}, {BX{1'b0}}, x} * w;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            y <= 0;
            val_sal <= 0;
        end else if (val & primero & ~ultimo) begin
            acc <= sesgo + {{NLOG{1'b0}}, {BX{1'b0}}, x} * w;
        end else if (~primero & ultimo) begin
            reg [WA-1:0] t;
            t = acc >> desp;
            y <= (t + 1) >> 1;
            val_sal <= 1;
        end
    end
endmodule
