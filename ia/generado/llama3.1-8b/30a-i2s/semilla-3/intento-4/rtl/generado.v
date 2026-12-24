module i2s #(parameter W = 24, parameter DIV = 4)
    (input clk,
     input rst,
     output reg bclk,
     output reg [1:0] lrck_reg,
     output reg sd_out,
     output reg pide,
     input [W-1:0] izq,
     input [W-1:0] der,
     output signed [W-1:0] izq_rx,
     output signed [W-1:0] der_rx,
     output [W-1:0] sd_in_reg,
     output reg val_rx);

reg [W-1:0] sd_out_reg;
reg lrck;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        bclk <= 1'b0;
        lrck_reg <= 2'b00;
        pide <= 1'b0;
        sd_out <= '0;
        sd_in_reg <= '0;
        val_rx <= 1'b0;
    end else begin
        if (lrck == 2'b00) begin
            bclk <= 1'b1;
        end else begin
            bclk <= 1'b0;
        end

        lrck <= ~lrck;

        if (bclk != bclk && lrck_reg == 2'b00) begin
            sd_out <= izq[W-1:W-32];
            pide <= 1'b1;
        end else begin
            pide <= 1'b0;
        end

        sd_out_reg <= sd_out;

        if (bclk != bclk && lrck == 2'b01) begin
            sd_in_reg <= der[W-1:W-32];
        end

        val_rx <= ~pide & sd_out_reg[W-1];

        bclk <= bclk;
    end
end

always @(posedge clk) begin
    if (rst == 1'b1) begin
        izq_rx <= '0;
        der_rx <= '0;
    end else begin
        if (lrck == 2'b00) begin
            izq_rx <= izq[W-1:W-32];
        end else begin
            izq_rx <= '0;
        end

        if (bclk != bclk && lrck == 2'b01) begin
            der_rx <= der[W-1:W-32];
        end

        bclk <= bclk;
    end
end

assign sd_out = sd_out_reg;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        lrck_reg <= '0;
    end else begin
        lrck_reg <= ~lrck_reg;
    end
end

assign pide = pide;

reg [DIV-1:0] bclk_cnt;

always @(posedge clk) begin
    if (rst == 1'b1) begin
        bclk_cnt <= '0;
    end else begin
        if (bclk != bclk && lrck_reg == 2'b00) begin
            bclk_cnt <= bclk_cnt + 1;
        end

        if (bclk_cnt == DIV-1) begin
            bclk_cnt <= '0;
        end

        bclk <= bclk;
    end
end

always @(posedge clk) begin
    if (rst == 1'b1) begin
        val_rx <= 1'b0;
    end else begin
        val_rx <= ~pide & sd_out_reg[W-1];
    end
end

assign lrck = lrck_reg;

assign sd_in = sd_in_reg;

endmodule
