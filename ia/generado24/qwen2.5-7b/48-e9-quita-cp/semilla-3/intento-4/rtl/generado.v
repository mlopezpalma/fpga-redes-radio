module quita_cp #(
    parameter N = 64,
    parameter CP = 16
)(
    input wire clk, rst,
    input wire [15:0] ent_re, ent_im,
    output reg sal_val,
    output reg [5:0] sal_k,
    output reg signed [15:0] sal_re, sal_im
);
    localparam D = 64;
    reg [N-1:0] re_reg, im_reg;
    wire [D-1:0] fft_in_real, fft_in_imag;
    wire [5:0] k;
    reg signed [15:0] fft_out_real, fft_out_imag;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            re_reg <= 0;
            im_reg <= 0;
            sal_val <= 0;
        end else begin
            re_reg <= {re_reg[N-2:0], ent_re};
            im_reg <= {im_reg[N-2:0], ent_im};
            if (sal_val == 1 && k == D - 1) begin
                fft_in_real <= re_reg[63:8];
                fft_in_imag <= im_reg[63:8];
                sal_val <= 0;
            end
        end
    end

    assign k = (re_reg[N-2] || re_reg[N-3]) ? 0 : $clog2({re_reg[N-1], re_reg[N-2]} + 1);

    // Definición del módulo FFT64
    module FFT64 #(
        parameter N = 64
    ) (
        input wire clk, rst,
        input wire ent_val,
        input wire [N-1:0] ent_re, ent_im,
        output reg sal_val,
        output reg [5:0] sal_k,
        output reg signed [15:0] sal_re, sal_im
    );
        // Implementación simplificada de FFT64 (solo para ejemplo)
        always_ff @(posedge clk or posedge rst) begin
            if (rst) begin
                sal_val <= 0;
                sal_k <= 0;
                sal_re <= 0;
                sal_im <= 0;
            end else if (ent_val && k == D - 1) begin
                sal_val <= 1;
                sal_k <= k[5:0];
                sal_re <= fft_out_real;
                sal_im <= fft_out_imag;
            end
        end
    endmodule

endmodule
