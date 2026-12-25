module fir_ts #(
    parameter N = 31,
    parameter WX = 16,
    parameter WC = 18,
    parameter FRAC = 17,
    parameter WA = 35,
    parameter WO = 16,
    parameter SIMETRICO = -1
) (
    input wire clk,
    input wire rst,
    input wire [WX-1:0] x,
    input wire x_val,
    output reg [WO-1:0] y,
    output reg y_val
);
localparam int N2 = N >> 1;

reg [WA-1:0] acc[N];
reg [WA-1:0] c[N];

initial begin
    // Load coefficients from HEX file or hardcoded for simulation purposes
    if (SIMETRICO == -1) begin
        c[0] = 32'd-65536; c[1] = 32'd-49872; c[2] = 32'd-21312; c[3] = 32'd-18432;
        c[4] = 32'd-10528; c[5] = 32'd-6960; c[6] = 32'd-4752; c[7] = 32'd-3120;
        c[8] = 32'd-1920; c[9] = 32'd-1224; c[10] = 32'd-696; c[11] = 32'd-456;
        c[12] = 32'd-272; c[13] = 32'd-184; c[14] = 32'd-104; c[15] = 32'd-64;
        c[16] = 32'd-32; c[17] = 32'd-16; c[18] = 32'd-8; c[19] = 32'd-4;
        c[20] = 32'd-2; c[21] = 32'd-1; c[22] = 32'd-0; c[23] = 32'd-1;
        c[24] = 32'd-2; c[25] = 32'd-4; c[26] = 32'd-8; c[27] = 32'd-16;
        c[28] = 32'd-32; c[29] = 32'd-64; c[30] = 32'd-128;
    end else begin
        c[0] = 32'd65536; c[1] = 32'd49872; c[2] = 32'd21312; c[3] = 32'd18432;
        c[4] = 32'd10528; c[5] = 32'd6960; c[6] = 32'd4752; c[7] = 32'd3120;
        c[8] = 32'd1920; c[9] = 32'd1224; c[10] = 32'd696; c[11] = 32'd456;
        c[12] = 32'd272; c[13] = 32'd184; c[14] = 32'd104; c[15] = 32'd64;
        c[16] = 32'd32; c[17] = 32'd16; c[18] = 32'd8; c[19] = 32'd4;
        c[20] = 32'd2; c[21] = 32'd1; c[22] = 32'd0; c[23] = 32'd1;
        c[24] = 32'd2; c[25] = 32'd4; c[26] = 32'd8; c[27] = 32'd16;
        c[28] = 32'd32; c[29] = 32'd64; c[30] = 32'd128;
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        acc <= '{default: 0};
        y_val <= 0;
    end else if (x_val) begin
        for (int i = 0; i < N2; i++) begin
            acc[i] <= c[N - 1 - i] * x + acc[i];
            acc[i + N2] <= c[i] * x - acc[i + N2];
        end
    end else if (!x_val) begin
        y_val <= 1;
        for (int i = 0; i < N2; i++) begin
            acc[i] <= acc[i + N2];
            acc[i + N2] <= 0;
        end
    end
end

always @(posedge clk or posedge rst) begin
    if (rst || !x_val) y_val <= 0;
    else y_val <= 1;
end

assign y = {acc[N-1], acc[30:16]};
endmodule
