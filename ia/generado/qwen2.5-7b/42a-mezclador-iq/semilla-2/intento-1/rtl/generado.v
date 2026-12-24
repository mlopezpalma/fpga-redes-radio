module mezclador_iq #(parameter W=12) (
    input wire clk,
    input wire rst,
    input wire signed [W-1:0] x,
    output reg signed [W+1:0] i,
    output reg signed [W+1:0] q,
    input wire signed [31:0] fcw
);
    parameter NCO_LATENCY = 4;
    parameter REG_LATENCY = 6;

    wire signed [A-1:0] coso, sino;
    wire signed [W+R-1:0] xi, qi;

    nco #(.N(32), .P(12), .A(A)) nco_inst (
        .clk(clk),
        .rst(rst),
        .fcw(fcw),
        .coso(coso),
        .sino(sino)
    );

    reg signed [W-1:0] x_reg;
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            x_reg <= 0;
            i <= 0;
            q <= 0;
        end else begin
            xi <= {x, 2'b0};
            qi <= {{W{1'b0}}, -xi};
            for (integer k = 0; k < REG_LATENCY + NCO_LATENCY; k = k + 1) begin
                if (k >= REG_LATENCY && k < REG_LATENCY + NCO_LATENCY) begin
                    i <= xi * coso >> R;
                    q <= qi * sino >> R;
                end else if (k == REG_LATENCY + NCO_LATENCY) begin
                    x_reg <= x;
                end
            end
        end
    end
endmodule
