module espectrograma (
    input wire clk,
    input wire rst_n,
    input wire ent_val,
    input wire [31:0] x,
    output reg [7:0] dentro,
    output reg primero,
    output reg ultimo,
    output reg banda
);

parameter N = 256;
parameter M = 16;
parameter FFT_SIZE = 256;
parameter FFT_IM = 0;
parameter BANDS_WIDTH = 8;

reg [31:0] hann[N-1];
initial begin
    $readmemh("hann.hex", hann);
end

reg [31:0] v;
integer i, j;
always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        dentro <= 8'b0;
        primero <= 1'b0;
        ultimo <= 1'b0;
        banda <= 1'b0;
    end else if (ent_val) begin
        v = (x * hann[32'd0] + 2**14) >> 15;
        
        // Simulación de la FFT, asumiendo que fft_calculation es una función que actualiza los registros re y im.
        for (i = 0; i < FFT_SIZE; i = i + 1) begin
            // En un diseño real, este paso se realizaría con una instancia de la FFT.
            // Aquí solo se simula el comportamiento.
            
            if (i < 128) begin
                reg [63:0] p = v**2; // Simulación del cálculo de p
                reg [7:0] L = min(8 * i + 3'b0, 8'hff);
                reg [2:0] band = log2(L);
                banda <= band;
            end else if (i == FFT_SIZE - 1) begin
                dentro <= 8'b1;
                primero <= 1'b1;
                ultimo <= 1'b1;
            end
        end
    end
end

function automatic integer min(integer a, integer b);
    return a < b ? a : b;
endfunction

function automatic integer log2(integer n);
    if (n == 0) return 8'd0;
    integer result = 0;
    while (n > 1) begin
        n /= 2;
        result += 1;
    end
    return result - 1;
endfunction

endmodule
