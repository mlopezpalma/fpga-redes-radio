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

// Lee los signos desde el archivo hex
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
        for (integer j = 0; j < N; j = j + 1) signos[j] <= 0;
    end else begin
        for (integer j = 0; j < N; j = j + 1) signos[j] <= buffer[j];
    end
end

endmodule
