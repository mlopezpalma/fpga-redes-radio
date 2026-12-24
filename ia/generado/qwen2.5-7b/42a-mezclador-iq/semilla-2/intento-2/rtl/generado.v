module mezclador_iq #(parameter W=12) (
    input wire clk,
    input wire rst,
    input wire signed [W-1:0] x,
    output reg signed [W+1:0] i,
    output reg signed [W+1:0] q,
    input wire signed [31:0] fcw
);
    parameter A = 16; // Bits del NCO
    parameter R = A - 1; // Bits que se quitan
    parameter NCO_LATENCY = 4;
    parameter REG_LATENCY = 6;

    reg signed [A-1:0] coso, sino;
    reg signed [W+R-1:0] xi, qi;
    wire signed [W+1:0] i_reg, q_reg;

    nco #(.N(32), .P(12)) nco_inst (
        .clk(clk),
        .rst(rst),
        .fcw(fcw),
        .coso(coso),
        .sino(sino)
    );

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            xi <= 0;
            qi <= 0;
            i_reg <= 0;
            q_reg <= 0;
        end else begin
            xi <= {x, R{1'b0}};
            qi <= {{W{1'b0}}, -xi};
            for (integer k = 0; k < REG_LATENCY + NCO_LATENCY; k = k + 1) begin
                if (k >= REG_LATENCY && k < REG_LATENCY + NCO_LATENCY) begin
                    i_reg <= xi * coso >> R;
                    q_reg <= qi * sino >> R;
                end else if (k == REG_LATENCY + NCO_LATENCY) begin
                    // Registramos x para el siguiente ciclo
                    xi <= {x, R{1'b0}};
                end
            end
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            i <= 0;
            q <= 0;
        end else begin
            i <= i_reg;
            q <= q_reg;
        end
    end
endmodule
