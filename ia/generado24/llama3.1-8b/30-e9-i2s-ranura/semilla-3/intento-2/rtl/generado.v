module i2s_s #(parameter W = 16, S = 16, DIV = 4)
(
    input   clk,
    input   rst,
    input   [W-1:0] izq,
    input   [W-1:0] der,
    output  reg pide,
    output  wire bclk,
    output  wire lrck,
    output  wire sd_out,
    output  wire sd_in,
    output  reg [W-1:0] izq_rx,
    output  reg [W-1:0] der_rx,
    output  reg val_rx
);

reg [31:0] cnt_bclk;
reg [W-1:0] izq_prev, der_prev;

always @(posedge clk) begin
    if (rst) begin
        cnt_bclk <= 'd0;
        pide <= 'd0;
        lrck <= 'd0;
        sd_out <= 'd0;
        sd_in <= 'd1;
        bclk <= 'd0;
        izq_rx <= 'd0;
        der_rx <= 'd0;
        val_rx <= 'd0;
    end else begin
        if (cnt_bclk == DIV) begin
            cnt_bclk <= 'd0;
            pide <= ~pide;
            lrck <= ~lrck;
            sd_out <= ~sd_out;
            bclk <= ~bclk;
        end else begin
            cnt_bclk <= cnt_bclk + 1;
        end

        if (cnt_bclk == (DIV-1)) begin
            izq_prev <= izq;
            der_prev <= der;
        end

        if (pide) begin
            sd_in <= 'd0;
        end else begin
            sd_in <= 'd1;
        end

        case (bclk)
            1'b0: begin
                lrck <= 'd0;
                izq_rx <= izq;
                der_rx <= der;
                val_rx <= (izq_prev == izq && der_prev == der);
            end
            1'b1: begin
                sd_out <= 'd1;
                sd_in <= 'd0;
                lrck <= 'd1;
                izq_rx <= 'z;
                der_rx <= 'z;
                val_rx <= 'z;
            end
        endcase
    end
end

always @(posedge clk) begin
    if (rst) bclk <= 'd0;
    else bclk <= ~bclk;
end

assign sd_out = (~pide && bclk);
assign izq_rx = pide ? {izq_prev, der_prev} : 'z;
assign der_rx = pide ? {der_prev, izq_prev} : 'z;

endmodule
