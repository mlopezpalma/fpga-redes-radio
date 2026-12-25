module modulador_iq #(
    parameter W = 12,
    parameter R = 15,
    localparam LATENCIA = 6
) (
    input wire clk,
    input wire rst,
    input wire [W-1:0] fcw,
    input wire signed [W-1:0] i,
    input wire signed [W-1:0] q,
    output reg signed [W+1:0] y
);
    import modelo_43a_nco from hdl.43a-nco.modelo;

    reg signed [W-1:0] s[LATENCIA];
    reg signed [W-1:0] c[LATENCIA];
    wire signed [R-1:0] ck;
    wire signed [R-1:0] sk;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (integer j = 0; j < LATENCIA; j = j + 1) begin
                s[j] <= 0;
                c[j] <= 0;
            end
            y <= 0;
        end else begin
            NCO.nco(fcw, {c, s}, ck, sk);
            y <= (i * ck - q * sk + (1 << R)) >> R;
        end
    end
endmodule
