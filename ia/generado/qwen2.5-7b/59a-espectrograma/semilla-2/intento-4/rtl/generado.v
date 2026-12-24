module espectrograma (
    input wire clk,
    input wire rst_n,
    input wire ent_val,
    input wire [31:0] x [255],
    output reg [7:0] dentro,
    output reg [7:0] primero,
    output reg [7:0] ultimo,
    output reg [3:0] banda
);

parameter N = 256;
localparam M = 8;

// Lee los valores de la tabla hann desde un archivo hex
reg [16:0] hann [N-1];
initial begin
    $readmemh("hann.hex", hann);
end

wire signed [15:0] re, im;
fft #(.N(N), .M(16), .SIGN(-1), .ENT_IM(0)) fft_inst (
    .clk(clk),
    .rst_n(rst_n),
    .ent_val(ent_val),
    .x(x),
    .re(re),
    .im(im)
);

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        dentro <= 8'b0;
        primero <= 8'b0;
        ultimo <= 8'b0;
        banda <= 4'b0;
    end else if (ent_val) begin
        reg [31:0] E = re * re + im * im;
        integer k, L;

        for (k = 0; k < 128; k = k + 1) begin
            L = min(8 * k + 3, 255);
            banda <= {L[2:0], 2'b0};
            if (E != 0) begin
                dentro <= E [7:0];
                primero <= E [15:8];
                ultimo <= E [23:16];
            end else begin
                dentro <= 8'h0;
                primero <= 8'h0;
                ultimo <= 8'h0;
            end
        end
    end
end

function automatic integer min(integer a, integer b);
begin
    if (a < b) begin
        return a;
    end else begin
        return b;
    end
endfunction

endmodule
