module quita_cp #(
    parameter N = 64,
    parameter CP = 16,
    parameter DATOS = 32 // bits por dato (I y Q)
)(
    input wire clk, rst,
    input wire [79:0] ent_val,
    input wire [15:0] ent_re, input wire [15:0] ent_im,
    output reg sal_val,
    output reg [5:0] sal_k,
    output reg [15:0] sal_re, output reg [15:0] sal_im
);
    localparam DATA_WIDTH = 32;
    reg [N-1:0][DATA_WIDTH-1:0] buffer_re, buffer_im;
    integer i;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sal_val <= 0;
            sal_k <= 0;
            sal_re <= 0;
            sal_im <= 0;
            for (i = 0; i < N; i = i + 1) begin
                buffer_re[i] <= 0;
                buffer_im[i] <= 0;
            end
        end else if (ent_val) begin
            for (i = CP; i < N; i = i + 1) begin
                buffer_re[i-CP] <= ent_re;
                buffer_im[i-CP] <= ent_im;
            end
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst || !ent_val) sal_val <= 0;
        else begin
            for (i = 0; i < N; i = i + 1) begin
                if (sal_val && i == N-1) begin
                    sal_k <= {sal_k[4:0], 1'b0};
                    sal_re <= buffer_re[i];
                    sal_im <= buffer_im[i];
                    sal_val <= 0;
                end else if (!sal_val) begin
                    sal_k <= {sal_k[5], sal_k[4:0]};
                    sal_re <= buffer_re[i-CP];
                    sal_im <= buffer_im[i-CP];
                    sal_val <= 1;
                end
            end
        end
    end
endmodule

module fft64 #(
    parameter N = 64,
    parameter W = 16
)(
    input wire clk, rst,
    input wire [N-1:0][W-1:0] re, im,
    output reg [5:0] k,
    output reg [W-1:0] re_out, im_out
);
    localparam K_WIDTH = 6;
    reg [K_WIDTH-1:0] k_reg;

    always @(posedge clk or posedge rst) begin
        if (rst) k_reg <= 0;
        else k_reg <= k;
    end

    assign re_out = re[k_reg];
    assign im_out = im[k_reg];

endmodule
