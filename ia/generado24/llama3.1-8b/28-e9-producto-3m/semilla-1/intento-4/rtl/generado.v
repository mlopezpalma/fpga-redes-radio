// fft.v

module fft (
    input  [31:0] wr, wi, ur, ui,
    output [31:0] re, im
);

    assign re = k1 - k3;
    assign im = k1 + k2;

    wire [31:0] k1, k2, k3;

    // Tres productos en lugar de cuatro
    assign k1 = wr * (ur + ui);
    assign k2 = ur * (wi - wr);
    assign k3 = ui * (wr + wi);

endmodule

// fft_retardo.v

module fft_retardo (
    input  [31:0] re, im,
    output [31:0] re_d, im_d
);

    reg [31:0] re_d_r, im_d_r;

    always @(posedge clk) begin
        if (rst) begin
            re_d <= 32'd0;
            im_d <= 32'd0;
        end else begin
            #2 re_d <= re_d_r;
            #2 im_d <= im_d_r;
        end
    end

endmodule

// fft_etapa.v

module fft_etapa (
    input  [31:0] wr, wi, ur, ui,
    output [31:0] re, im
);

    wire [31:0] re_d, im_d;

    fft fft_inst (
        .wr(wr), .wi(wi), .ur(ur), .ui(ui),
        .re(re_d), .im(im_d)
    );

    fft_retardo retardo_inst (
        .clk(clk), .rst(rst), .re(re_d), .im(im_d),
        .re_d(re), .im_d(im)
    );

endmodule

// fft64.v

module fft64 (
    input  [31:0] wr, wi, ur, ui,
    output [31:0] re, im
);

    wire [31:0] re_d, im_d;

    fft fft_inst (
        .wr(wr), .wi(wi), .ur(ur), .ui(ui),
        .re(re_d), .im(im_d)
    );

endmodule

// fft64_banco.v

module fft64_banco (
    input  clk,
    input  rst,
    input  [31:0] wr, wi, ur, ui
);

    reg [31:0] re, im;

    always @(posedge clk) begin
        if (rst) begin
            re <= 32'd0;
            im <= 32'd0;
        end else begin
            // Compara bit a bit con modelo.fft
            if (re != fft.re || im != fft.im)
                $error("Error en banco de soluciones");
        end
    end

endmodule

// fft_banco.v

module fft_banco (
    input  clk,
    input  rst,
    input  [31:0] wr, wi, ur, ui
);

    reg [31:0] re, im;

    always @(posedge clk) begin
        if (rst) begin
            re <= 32'd0;
            im <= 32'd0;
        end else begin
            // Compara bit a bit con modelo.fft
            if (re != fft.re || im != fft.im)
                $error("Error en banco de soluciones");
        end
    end

endmodule

// fft_banco_top.v

module fft_banco_top (
    input  clk,
    input  rst,
    input  [31:0] wr, wi, ur, ui
);

    fft64 fft_inst (
        .wr(wr), .wi(wi), .ur(ur), .ui(ui),
        .re(re), .im(im)
    );

    fft64_banco banco_inst (
        .clk(clk), .rst(rst), .wr(wr), .wi(wi), .ur(ur), .ui(ui),
        .re(re), .im(im)
    );

endmodule
