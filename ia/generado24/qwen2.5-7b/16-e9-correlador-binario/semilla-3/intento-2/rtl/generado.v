module correlador_binario #(parameter LN=6, B=8, W=B+LN+1) (
    input wire clk,
    input wire rst,
    input wire val,
    input wire [B-1:0] x,
    output reg signed [W-1:0] y,
    output reg listo
);

localparam N = 2**LN;
localparam A = 120;
reg signed [W-1:0] buffer [N-1:0];
integer i;

initial begin
    $readmemh("rtl/signo.hex", signos);
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        y <= 0;
        listo <= 0;
        for (i = 0; i < N; i = i + 1) buffer[i] <= 0;
    end else begin
        if (val) begin
            integer k;
            signed [W-1:0] sum;
            sum = 0;
            for (k = 0; k < N; k = k + 1) begin
                sum = sum + signos[k] ? -x : x;
                buffer[k] <= signos[k] ? -x : x;
            end
        end else if (i >= N-1) begin
            y <= sum;
            listo <= i == N + LN - 2;
        end
    end
end

always @(posedge clk or negedge rst) begin
    if (!rst) begin
        signos[0] <= 0;
        signos[1] <= 0;
        signos[2] <= 0;
        signos[3] <= 0;
        signos[4] <= 0;
        signos[5] <= 0;
        signos[6] <= 0;
        signos[7] <= 0;
        signos[8] <= 0;
        signos[9] <= 0;
        signos[10] <= 0;
        signos[11] <= 0;
        signos[12] <= 0;
        signos[13] <= 0;
        signos[14] <= 0;
        signos[15] <= 0;
        signos[16] <= 0;
        signos[17] <= 0;
        signos[18] <= 0;
        signos[19] <= 0;
        signos[20] <= 0;
        signos[21] <= 0;
        signos[22] <= 0;
        signos[23] <= 0;
        signos[24] <= 0;
        signos[25] <= 0;
        signos[26] <= 0;
        signos[27] <= 0;
        signos[28] <= 0;
        signos[29] <= 0;
        signos[30] <= 0;
        signos[31] <= 0;
        signos[32] <= 0;
        signos[33] <= 0;
        signos[34] <= 0;
        signos[35] <= 0;
        signos[36] <= 0;
        signos[37] <= 0;
        signos[38] <= 0;
        signos[39] <= 0;
        signos[40] <= 0;
        signos[41] <= 0;
        signos[42] <= 0;
        signos[43] <= 0;
        signos[44] <= 0;
        signos[45] <= 0;
        signos[46] <= 0;
        signos[47] <= 0;
        signos[48] <= 0;
        signos[49] <= 0;
        signos[50] <= 0;
        signos[51] <= 0;
        signos[52] <= 0;
        signos[53] <= 0;
        signos[54] <= 0;
        signos[55] <= 0;
        signos[56] <= 0;
        signos[57] <= 0;
        signos[58] <= 0;
        signos[59] <= 0;
        signos[60] <= 0;
        signos[61] <= 0;
        signos[62] <= 0;
        signos[63] <= 0;
    end else begin
        for (i = 0; i < N; i = i + 1) signos[i] <= buffer[i];
    end
end

endmodule
