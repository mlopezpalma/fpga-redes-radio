module booth #(parameter W = 16) (
    input clk,
    input rst,
    input inicio,
    input signed [W-1:0] a,
    input signed [W-1:0] b,
    output reg signed [(2*W)-1:0] p,
    output reg listo
);

reg [(W/2)-1:0] acum;
reg [(W-1):0] am;

always @(posedge clk) begin
    if (rst == 1) begin
        acum <= 0;
        am <= 0;
    end else if (inicio == 1) begin
        listo <= 0;
        p <= 0;
        acum <= 0;
        am <= a;
    end else begin
        casez ({b[W-3:W-2], b[W-1]})
            4'b000 : acum <= acum + am; // suma al acumulador 0
            4'b001 : acum <= acum - am; // resta al acumulador 0
            4'b010 : acum <= acum + 2*am; // suma 2 al acumulador 0
            4'b011 : acum <= acum - 2*am; // resta 2 al acumulador 0
            default: begin
                am[15:12] <= {1'b0, b[W-3], b[W-2], b[W-1]};
                am[11:8] <= {b[W-4], b[W-5], b[W-6], 1'b0};
                am[7:0] <= 0;
                am <= am >> 2;
                acum <= acum << 1;
            end
        endcase
        if (acum[W/2-1] != 0) listo <= 1;
    end
end

always @(posedge clk) begin
    if (rst == 1) p <= 0;
    else if (listo == 1) p <= acum << (W/2);
end

endmodule
