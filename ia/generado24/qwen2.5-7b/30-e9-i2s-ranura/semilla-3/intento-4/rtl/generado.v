module i2s_s #(parameter W=16, parameter S=16, parameter DIV=4) (
    input clk,
    input rst,
    input signed [W-1:0] izq,
    input signed [W-1:0] der,
    output reg bclk,
    input lrck,
    output sd_out,
    input sd_in,
    output reg izq_rx,
    output reg der_rx,
    output reg val_rx
);

reg [31:0] clk_count;
reg [S-1:0] data_l, data_r;
reg [W-1:0] data_reg_l, data_reg_r;
reg [DIV-1:0] div_count;

initial begin
    bclk = 0;
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        clk_count <= 0;
        div_count <= 0;
        data_l <= 0;
        data_r <= 0;
        data_reg_l <= 0;
        data_reg_r <= 0;
        izq_rx <= 1'b0;
        der_rx <= 1'b0;
        val_rx <= 1'b0;
    end else begin
        if (clk_count == DIV-1) begin
            clk_count <= 0;
            div_count <= div_count + 1;
        end else begin
            clk_count <= clk_count + 1;
        end

        case ({lrck, div_count})
            2'b00: begin // Wait for first bit of left channel data
                if (div_count == 0) begin
                    data_reg_l <= izq;
                    data_reg_r <= der;
                end
            end
            2'b10: begin // Left channel data valid, shift to right and prepare for next sample
                if (div_count >= S-1) begin
                    data_l <= {data_l[30:0], sd_in};
                    data_r <= {data_r[30:0], sd_in};
                end
            end
            2'b01: begin // Right channel data valid, shift to right and prepare for next sample
                if (div_count >= S-1) begin
                    data_l <= {data_l[30:0], sd_in};
                    data_r <= {data_r[30:0], sd_in};
                end
            end
            2'b11: begin // Both channels valid, shift to output and prepare for next sample
                if (div_count >= S-1) begin
                    izq_rx <= data_l[W-1];
                    der_rx <= data_r[W-1];
                    val_rx <= 1;
                    bclk <= ~bclk;
                end else begin
                    izq_rx <= 0;
                    der_rx <= 0;
                    val_rx <= 0;
                end
            end
        endcase

    end
end

assign sd_out = bclk;

endmodule
