module suma_recursiva #( parameter W=12, parameter N=8)( input logic clk, input logic rst, input logic ent_val, input signed [(W-1):0] x, output logic sal_val, output signed [(W+$clog2(N)):0] y );

logic signed [(W-1):0] x_anterior;
logic signed [(W+$clog2(N)):0] y_anterior;

reg signed [(W+$clog2(N)):0] y_int; // Declarar y como una variable interna

always_ff @(posedge clk)
begin
    if (rst == 1'b1) begin
        x_anterior <= '0;
        y_anterior <= '0;
        y_int <= '0;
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
        1'b0: y_int = y_anterior;
        default: y_int = y_anterior + x - {N{x[N-1]}};
    endcase
end

assign y = y_int;

endmodule
