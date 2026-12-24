module i2s #(parameter W = 24, parameter DIV = 4) (
    input clk,
    input rst,
    output reg bclk,
    output reg lrck,
    output reg [W - 1:0] izq_rx,
    output reg [W - 1:0] der_rx,
    input [W - 1:0] sd_in,
    output reg pide
);

reg [(W * DIV) - 1:0] bits;
reg [(W + 32) - 1:0] trama;

always @(posedge clk)
begin
    if (rst)
        bclk <= 0;
    else
    begin
        if ((~bclk) && (lrck != lrck_prev))
            pide <= 1;
        else
            pide <= 0;
        lrck_prev <= lrck;
        trama[(W + 32 - 1):32] <= {izq_rx, der_rx};
        bits[(W * DIV - W +: W)] <= sd_in;
    end
end

always @(posedge clk)
begin
    if (rst || pide)
        bclk <= 0;
    else
        bclk <= (~bclk) && ((DIV > 0) && (!(lrck_prev ^ lrck)));
end

always @(posedge clk)
begin
    if (rst || pide)
        izq_rx <= 0;
    else
        izq_rx <= bits[(W * DIV - W +: W)];
end

always @(posedge clk)
begin
    if (rst || pide)
        der_rx <= 0;
    else
        der_rx <= {32{1'b0}, bits[(W * DIV) - W:(W * DIV)]};
end

reg [1:0] lrck_prev;

initial
begin
    rst <= 1;
    #10 rst <= 0;
end

endmodule
