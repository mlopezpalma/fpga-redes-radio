module i2s #(parameter W=24, parameter DIV=4) (
    input clk,
    output reg lrck,
    output reg [W-1:0] sd_out,
    input [W-1:0] izq,
    input [W-1:0] der,
    output bclk,
    output pide,
    input rst
);
    reg [63:0] periodos;
    reg [DIV-1:0] counter;
    reg [W-1:0] data_out;
    reg lrck_state;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            lrck <= 0;
            bclk <= 0;
            pide <= 0;
            periodos <= 64'b0;
            counter <= 0;
            data_out <= 0;
        end else begin
            if (counter == DIV-1) begin
                bclk <= ~bclk;
                counter <= 0;
            end else begin
                counter <= counter + 1;
            end

            if ((counter == 0) && (lrck_state == 0)) begin
                lrck <= 1;
            end else if ((counter == 32) && (lrck_state == 1)) begin
                lrck <= 0;
            end

            if (bclk == 1'b0 && counter == 0) begin
                pide <= 1;
                periodos[63] <= data_out[W-1];
            end else if (bclk == 1'b1 && counter == 0) begin
                pide <= 0;
            end

            if ((lrck_state == 0) && (counter == 0)) begin
                sd_out <= izq;
            end else if ((lrck_state == 1) && (counter == 32)) begin
                sd_out <= der;
            end

            lrck_state <= ~lrck_state;
        end
    end
endmodule
