module i2s_s #(parameter W = 16, S = 16, DIV = 4)
(
    input clk,
    input rst,
    input [W-1:0] izq,
    input [W-1:0] der,
    output reg pide,
    output reg bclk,
    output reg lrck,
    output reg sd_out,
    input sd_in,
    output reg [W-1:0] izq_rx,
    output reg [W-1:0] der_rx,
    output reg val_rx
);

reg [DIV-1:0] cnt_bclk;
reg bclk_prev;

always @(posedge clk)
begin
    if (rst) begin
        pide <= 0;
        bclk <= 0;
        lrck <= 0;
        sd_out <= 0;
        izq_rx <= 0;
        der_rx <= 0;
        val_rx <= 0;
    end else begin
        cnt_bclk <= cnt_bclk + 1;
        if (cnt_bclk == DIV-1) begin
            bclk <= ~bclk_prev;
            lrck <= 1'b0; // izquierdo
            sd_out <= 1'b0;
            pide <= 0;
            cnt_bclk <= 0;
        end else begin
            lrck <= (cnt_bclk == DIV-2);
            sd_out <= (cnt_bclk == DIV-3);
        end
    end
end

always @(posedge bclk)
begin
    if (~pide) begin
        pide <= 1;
        izq_rx[W-1] <= izq[W-1];
        der_rx[W-1] <= der[W-1];
    end else begin
        pide <= 0;
        val_rx <= (izq[W-1] ^ der[W-1]);
    end
end

assign bclk_prev = bclk;

always @(posedge clk)
begin
    if (~pide) begin
        izq_rx <= izq;
        der_rx <= der;
    end
end

endmodule
