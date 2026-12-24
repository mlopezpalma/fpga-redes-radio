module i2s #(parameter W = 24, parameter DIV = 4)
    (input clk,
     input rst,
     output reg bclk,
     output lrck,
     output sd_out,
     output pide,
     input [W-1:0] izq,
     input [W-1:0] der,
     output signed [W-1:0] izq_rx,
     output signed [W-1:0] der_rx,
     output [W-1:0] sd_in,
     output val_rx);

reg [W-1:0] sd_out_reg;
reg lrck_reg;
reg pide_reg;
reg bclk_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        bclk <= 1'b0;
        lrck <= 1'b0;
        pide <= 1'b0;
        sd_out <= '0;
        sd_in <= '0;
        val_rx <= '0;
    end else begin
        if (lrck_reg == 1'b0) begin
            bclk <= 1'b1;
        end else begin
            bclk <= 1'b0;
        end

        lrck_reg <= ~lrck_reg;

        if (bclk != bclk_reg && lrck_reg == 1'b0) begin
            sd_out <= izq[W-1:W-32];
            pide <= 1'b1;
        end else begin
            pide <= 1'b0;
        end

        sd_out_reg <= sd_out;

        if (bclk != bclk_reg && lrck_reg == 1'b1) begin
            sd_in <= der[W-1:W-32];
        end

        val_rx <= ~pide & sd_out_reg[W-1];

        bclk_reg <= bclk;
    end
end

always @(posedge clk) begin
    if (rst == 1'b1) begin
        izq_rx <= '0;
        der_rx <= '0;
    end else begin
        if (lrck_reg == 1'b0) begin
            izq_rx <= izq[W-1:W-32];
        end else begin
            izq_rx <= '0;
        end

        if (bclk != bclk_reg && lrck_reg == 1'b1) begin
            der_rx <= der[W-1:W-32];
        end

        bclk_reg <= bclk;
    end
end

assign sd_out = sd_out_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        lrck <= '0;
    end else begin
        lrck <= ~lrck;
    end
end

assign pide = pide_reg;

reg [DIV-1:0] bclk_cnt;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        bclk_cnt <= '0;
    end else begin
        if (bclk != bclk_reg) begin
            bclk_cnt <= bclk_cnt + 1;
        end

        if (bclk_cnt == DIV-1) begin
            bclk_cnt <= '0;
        end

        bclk_reg <= bclk;
    end
end

always @(posedge clk) begin
    if (rst == 1'b1) begin
        val_rx <= '0;
    end else begin
        val_rx <= ~pide & sd_out[W-1];
    end
end

endmodule
