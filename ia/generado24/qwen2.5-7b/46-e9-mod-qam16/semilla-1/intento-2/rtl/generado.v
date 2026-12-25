module mod_qam16 #(
    parameter L=4,
    localparam NIVEL0 = 3,
    localparam NIVEL1 = 1,
    localparam NIVEL2 = -1,
    localparam NIVEL3 = -3
) (
    input wire clk, rst,
    input wire [3:0] d,
    input wire pide,
    output reg signed [15:0] i,
    output reg signed [15:0] q,
    output reg iq_val
);
    localparam NIVEL = {NIVEL3, NIVEL2, NIVEL1, NIVEL0};
    
    reg signed [15:0] ai, aq;
    wire signed [15:0] fi, fq;

    // Simulable FIR filter
    module fir #(
        parameter TAP = 4,
        parameter COEF = 32'h10000000, // Example coefficient (adjust as needed)
        parameter FRAC = 16
    ) (
        input wire clk, rst,
        input wire [TAP-1:0] x,
        output reg signed [FRAC-1:0] y
    );
        reg signed [FRAC+31:0] s;
        
        always @(posedge clk or posedge rst) begin
            if (rst) begin
                s <= 0;
                y <= 0;
            end else begin
                s <= {s[FRAC+30:0], x[0]};
                y <= s[FRAC+31:FRAC];
            end
        end
    endmodule

    fir #(.TAP(L), .COEF(32'h10000000), .FRAC(16)) fir_i (
        .clk(clk),
        .rst(rst),
        .x(ai),
        .y(fi)
    );

    fir #(.TAP(L), .COEF(32'h10000000), .FRAC(16)) fir_q (
        .clk(clk),
        .rst(rst),
        .x(aq),
        .y(fq)
    );

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            i <= 0;
            q <= 0;
            iq_val <= 0;
        end else if (pide) begin
            int d0 = d >> 2 & 3;
            int d1 = d & 3;
            ai <= NIVEL[d0];
            aq <= NIVEL[d1];
            i <= fi;
            q <= fq;
            iq_val <= 1;
        end else begin
            i <= i;
            q <= q;
            iq_val <= 0;
        end
    end

endmodule
