// Módulo modulador IQ con el NCO de hdl/43a-nco
module modulador_iq #(parameter W=12) (
    input clk,
    input rst,
    input [W-1:0] fcw,
    input signed [W-1:0] i, q,
    output reg signed [(W+1):0] y
);
    // NCO de 43a
    wire signed [15:0] c, s;
    nco #(6) nco_inst (
        .clk(clk),
        .rst(rst),
        .fcw(fcw[31:0]),
        .out({c, s})
    );

    // Redondeo y latencia de 42a
    wire signed [W-1:0] a = i * c - q * s;
    always @(posedge clk) begin
        if (rst) begin
            y <= 'b0;
        end else begin
            y <= ((a + (1 << (R - 1))) >> R);
        end
    end

endmodule

// NCO de hdl/43a-nco
module nco #(parameter LATENCIA=6) (
    input clk,
    input rst,
    input [31:0] fcw,
    output reg signed [15:0] out
);
    // Código del módulo nco de 43a

endmodule
