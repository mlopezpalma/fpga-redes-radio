module espectrometro #(parameter N=64, parameter W=16, parameter L=2)(
    input wire clk,
    input wire rst,
    input wire ent_val,
    input wire [W-1:0] ent_re,
    input wire [W-1:0] ent_im,
    output reg sal_val,
    output reg [log2(N)-1:0] sal_k,
    output reg [2*W+L-1:0] sal_pot
);
    parameter N_LOG = $clog2(N);

    // Función para extensión de signo
    function sign_ext;
        input [W-1:0] value;
        output reg [2*W-1:0] result;
        assign result = (value >> W) ? {2*W{1'b1}} : {2*W{1'b0}};
    endfunction

    // Instanciación de la FFT
    wire [N_LOG-1:0] sal_k_fft;
    reg [2*W-1:0] re, im;
    reg [2*W+L-1:0] pot;
    reg [N_LOG-1:0] tramas;

    // Puertos de salida de la FFT
    wire [2*W-1:0] fft_out_real;
    wire [2*W-1:0] fft_out_imag;

    fft #(.N(N), .W(W)) fft_inst (
        .clk(clk),
        .rst(rst),
        .ent_val(ent_val),
        .ent_re(re),
        .ent_im(im),
        .sal_val(1'b0), // No se usa directamente en este módulo
        .sal_k(sal_k_fft),
        .fft_out_real(fft_out_real),
        .fft_out_imag(fft_out_imag)
    );

    // Calcular |X[k]|²
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sal_val <= 0;
            sal_k <= 0;
            sal_pot <= 0;
            k <= 0;
            tramas <= 0;
            pot <= 0;
        end else if (ent_val) begin
            re <= {W{1'b0}} + sign_ext(ent_re);
            im <= {W{1'b0}} + sign_ext(ent_im);
            k <= 0;
            tramas <= tramas + 1;
            pot <= pot + fft_out_real * fft_out_real + fft_out_imag * fft_out_imag;
        end else if (tramas == (2**L)) begin
            sal_val <= 1;
            sal_k <= k;
            sal_pot <= pot;
            k <= k + 1;
            tramas <= 0;
            pot <= {2*W+L{1'b0}};
        end else begin
            sal_val <= 0;
            k <= k;
        end
    end

endmodule
