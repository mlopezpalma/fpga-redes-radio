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

    reg signed [A-1:0] coso, sino;
    reg signed [W+R-1:0] xi, qi;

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
            i <= 0;
            q <= 0;
        end else begin
            // Retrasamos la entrada x en 4 ciclos para multiplicarla con el oscilador local
            xi <= {x, R{1'b0}};
            qi <= {{W{1'b0}}, -xi};

            // Procesamos los registros de retraso y redondeo
            for (integer k = 0; k < 6; k = k + 1) begin
                if (k >= 4 && k < 6) begin
                    i <= xi * coso >> R;
                    q <= qi * sino >> R;
                end else if (k == 6) begin
                    // Registramos x para el siguiente ciclo
                    xi <= {x, R{1'b0}};
                end
            end
        end
    end
endmodule
