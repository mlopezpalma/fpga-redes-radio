module mezclador_iq #(
    parameter W = 12
) (
    input wire signed [W-1:0] x,
    input wire signed [31:0] fcw,
    output reg signed [W+15:0] i,
    output reg signed [W+15:0] q,
    input wire clk,
    input wire rst
);

    localparam N = 32;
    localparam P = 12;
    localparam A = 16;
    localparam LATENCIA = 4 + 6;

    reg signed [W-1:0] x_reg [LATENCIA-1:0];
    reg signed [A-1:0] coso [N-1:0];
    reg signed [A-1:0] sino [N-1:0];

    // NCO instantiation
    nco #(.N(N), .P(P), .A(A)) nco_inst (
        .clk(clk),
        .rst(rst),
        .fcw(fcw),
        .coso(coso),
        .sino(sino)
    );

    always @(posedge clk) begin
        if (rst) begin
            for (int i = 0; i < LATENCIA; i = i + 1) begin
                x_reg[i] <= 0;
            end
            i <= 0;
            q <= 0;
        end else begin
            x_reg[0] <= x;
            for (genvar j = 0; j < LATENCIA - 1; j = j + 1) begin
                x_reg[j + 1] <= x_reg[j];
            end

            // Calculate i and q
            reg signed [W+15:0] temp_i, temp_q;
            temp_i = (x_reg[3] * coso[fcw[A-1:A]] + 2**15) >> 15;
            temp_q = (2**15 - x_reg[3] * sino[fcw[A-1:A]]) >> 15;

            i <= temp_i;
            q <= temp_q;
        end
    end

endmodule
