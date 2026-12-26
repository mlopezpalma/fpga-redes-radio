module mod_qam16 #(parameter L=4) (
    input wire clk,
    input wire rst,
    input wire [3:0] d,
    input wire pide,
    output reg signed [15:0] i,
    output reg signed [15:0] q,
    output reg iq_val
);

localparam NIVEL = 4;
reg [2:0] ai[NIVEL-1:0];
reg [2:0] aq[NIVEL-1:0];

initial begin
    ai[0] = 3; // 0b11
    ai[1] = 1; // 0b01
    ai[2] = -1; // 0b00
    ai[3] = -3; // 0b10

    aq[0] = 3; // 0b11
    aq[1] = 1; // 0b01
    aq[2] = -1; // 0b00
    aq[3] = -3; // 0b10
end

reg [L-1:0] idx;
reg signed [15:0] ai_in, aq_in;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        i <= 0;
        q <= 0;
        iq_val <= 0;
        idx <= 0;
    end else if (pide) begin
        idx <= idx + 1;
        if (idx == L) begin
            ai_in = {d[2:0], d[3]};
            aq_in = {d[1], d[3:2]};
            i <= ai_in << 8; // Shift to sign-extend
            q <= aq_in << 8; // Shift to sign-extend
            iq_val <= 1;
        end else begin
            i <= 0;
            q <= 0;
            iq_val <= 0;
        end
    end else begin
        i <= 0;
        q <= 0;
        iq_val <= 0;
    end
end

endmodule
