module i2s #(
    parameter W = 24,
    parameter DIV = 4
)(input clk, input rst, output reg lrck, output reg [W-1:0] izq_rx, output reg [W-1:0] der_rx, input sd_in, output reg pide);
    
    // Internal signals
    reg [3:0] bclk_cnt;
    reg bclk;
    reg [63:0] periodos;
    reg [W-1:0] izq, der;
    reg [63:0] bits_out;
    integer k;

    always @(posedge clk) begin
        if (rst) begin
            lrck <= 0;
            izq_rx <= 0;
            der_rx <= 0;
            bclk_cnt <= 0;
            periodos <= 0;
            pide <= 0;
            bits_out <= 0;
            k <= 0;
        end else begin
            if (bclk) begin
                // Update periodos and subidas
                periodos[63*k +: 64] <= {lrck, bits_out};
                subidas[k+1] <= $time - subidas[k];
                k <= k + 1;
            end

            // Bajar bclk: el dato del periodo ya está quieto
            if (bclk && !bclk_prev) begin
                periodos[63*k +: 64] <= {lrck, bits_out};
                subidas[k+1] <= $time - subidas[k];
                k <= k + 1;
            end

            // Update bclk and pide
            if (bclk_cnt == DIV-1) begin
                bclk <= !bclk;
                bclk_cnt <= 0;
            end else begin
                bclk_cnt <= bclk_cnt + 1;
            end

            // Update lrck, izq_rx and der_rx
            if (!lrck && bits_out[63] == 1) begin
                lrck <= !lrck;
                if (k > 0) begin
                    izq_rx <= {W{periodos[62*k +: W]}};
                    der_rx <= {W{periodos[63*k +: W]}};
                end
            end

            // Update bits_out and pide
            if (!bclk && k < 13) begin
                bits_out[63-k] <= sd_in;
                pide <= 1;
            end else begin
                pide <= 0;
            end

            bclk_prev <= bclk;
        end
    end
endmodule
