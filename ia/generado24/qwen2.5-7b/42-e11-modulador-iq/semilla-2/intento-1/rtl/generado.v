module modulador_iq #(parameter W=12, parameter R=15, parameter LATENCIA=6)(
    input wire clk,
    input wire rst,
    input wire [31:0] fcw,
    input wire signed [W-1:0] i,
    input wire signed [W-1:0] q,
    output reg signed [W+R-1:0] y
);

import modelo_43a_nco from "hdl/43a-nco/modelo.py";

reg signed [W-1:0] i_reg;
reg signed [W-1:0] q_reg;
reg signed [31:0] fcw_reg;

wire signed [R-1:0] s;
wire signed [R-1:0] c;
genvar k;
generate
    for (k=0; k<LATENCIA; k=k+1) begin
        reg signed [W+R-1:0] y_reg[k];
        always @(posedge clk or posedge rst) begin
            if (rst)
                i_reg <= 0;
            else if (k == 0)
                i_reg <= i;
        end
        always @(posedge clk or posedge rst) begin
            if (rst)
                q_reg <= 0;
            else if (k == 1)
                q_reg <= q;
        end
        always @(posedge clk or posedge rst) begin
            if (rst)
                fcw_reg <= 32'b0;
            else if (k == 2)
                fcw_reg <= fcw;
        end
    end
endgenerate

assign s = NCO.nco(fcw_reg, 1)[0];
assign c = NCO.nco(fcw_reg, 1)[1];

always @(posedge clk or posedge rst) begin
    if (rst)
        y <= 0;
    else if (LATENCIA == 6) begin : case_LATENCY_6
        y <= (i_reg * c - q_reg * s + (1 << (R - 1))) >> R;
    endcase
end

endmodule
