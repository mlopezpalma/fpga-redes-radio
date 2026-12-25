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
            i <= ai;
            q <= aq;
            iq_val <= 1;
        end else begin
            i <= i;
            q <= q;
            iq_val <= 0;
        end
    end

endmodule
