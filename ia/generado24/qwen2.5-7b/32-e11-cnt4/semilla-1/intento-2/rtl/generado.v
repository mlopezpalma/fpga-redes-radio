module tmds_coder #(
    parameter WIDTH = 8,
    parameter LATENCY = 2
) (
    input wire clk,
    input wire rst,
    input wire de,
    input wire [1:0] c,
    input wire [7:0] d,
    output reg [9:0] q
);

    // Registro para almacenar la disparidad acumulada dividida entre 2
    reg [3:0] disparity_reg;

    always @(posedge clk or posedge rst) begin
        if (rst)
            disparity_reg <= 4'b0;
        else
            disparity_reg <= {disparity_reg[2:0], (disparity_reg[3] ^ c) & de};
    end

    // Codificación TMDS
    always @(posedge clk or posedge rst) begin
        if (rst)
            q <= 10'b0;
        else if (~de)
            q <= {c, d}; // Mantener el banco de soluciones sin cambios
        else
            q <= {{disparity_reg[3], disparity_reg[2:0]}, c, d};
    end

endmodule
