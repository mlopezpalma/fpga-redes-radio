module i2s_s #(parameter W=16, S=16, DIV=4) (
    input clk,
    input rst,
    input signed [W-1:0] izq,
    input signed [W-1:0] der,
    output reg bclk,
    input lrck,
    output sd_out,
    input sd_in,
    output reg [W-1:0] izq_rx,
    output reg [W-1:0] der_rx,
    output val_rx
);
    reg [31:0] clk_count;
    reg [S-1:0] data_l, data_r;
    reg [DIV-1:0] div_count;
    reg [2*S-1:0] buffer;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            bclk <= 0;
            div_count <= 0;
            buffer <= 0;
            izq_rx <= 0;
            der_rx <= 0;
            val_rx <= 0;
        end else begin
            if (div_count == DIV-1) begin
                bclk <= ~bclk;
                div_count <= 0;
            end else begin
                div_count <= div_count + 1;
            end

            case ({lrck, bclk})
                2'b00: buffer <= {buffer[S-2+:S], izq[15:8], der[15:8]};
                2'b01: buffer <= {buffer[S-2+:S], izq[7:0], der[7:0]};
                default: buffer <= buffer;
            endcase

            if (bclk == 0) begin
                sd_out <= ~sd_in;
            end

            if (bclk == 1 && lrck == 0) begin
                izq_rx <= data_l;
                der_rx <= data_r;
                val_rx <= 1;
            end else begin
                val_rx <= 0;
            end
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            data_l <= 0;
            data_r <= 0;
        end else begin
            if (div_count == DIV-1 && lrck == 0) begin
                data_l <= buffer[S-2*S+7:6*S-3*S];
                data_r <= buffer[6*S-2*S+7:9*S-5*S];
            end
        end
    end
endmodule
