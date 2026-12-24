module espectrograma import fft_pkg::fft;
import params_pkg::*;

input wire clk, rst;
input wire ent_val;
input wire [15:0] x [255:0];
output reg [7:0] banda_out [255:0];

reg [16:0] hann [255:0];
initial begin
    $readmemh("hann.hex", hann);
end

reg [31:0] p [255:0];
wire [15:0] re [255:0], im [255:0];
fft #(.N(256), .DIN_W(16), .FFT_DIR(-1), .SHIFT(0)) fft_inst (
    .clk(clk),
    .rst(rst),
    .ent_val(ent_val),
    .din(x),
    .dout(re, im)
);

reg [7:0] dentro;
wire [31:0] banda_hex [255:0];
initial begin
    $readmemh("bandas.hex", banda_hex);
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        banda_out <= '{default: 8'b0};
    end else if (ent_val) begin
        for (genvar i = 0; i < 256; i = i + 1) begin : gen_banda
            p[i] = re[i]**2 + im[i]**2;
            dentro = (i < 128) ? {3'b0, log2_mitchell(p[i])} : 8'h0;
            banda_out[i] = banda_hex[dentro];
        end
    end
end

function integer log2_mitchell(input integer value);
    if (value == 0) begin
        return 0;
    end else begin
        return $clog2(value / 8) + 3;
    end
endfunction

endmodule
