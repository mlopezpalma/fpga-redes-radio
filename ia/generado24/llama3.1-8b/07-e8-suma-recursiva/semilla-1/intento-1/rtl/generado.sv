module suma_recursiva #( parameter W=12, parameter N=8)( input logic clk, input logic rst, input logic ent_val, input signed [(W-1):0] x, output logic sal_val, output signed [(W+$clog2(N)-1]:0] y );

logic signed [(W-1):0] x_anterior;
logic signed [(W+$clog2(N)-1):0] y_anterior;

always_ff @(posedge clk)
begin
    if (rst == 1'b1) begin
        x_anterior <= '0;
        y_anterior <= '0;
    end
    else if (ent_val == 1'b1) begin
        x_anterior <= x;
        y_anterior <= y_anterior + x - {N{x[N-1]}};
    end
end

assign sal_val = ent_val;

always_comb
begin
    case (ent_val)
        1'b0: y = y_anterior;
        default: y = y_anterior + x - {N{x[N-1]}};
    endcase
end

endmodule
