// Mezclador complejo con NCO de 43a
module mezclador_complejo #(parameter W=12) (
    input wire clk,
    input wire rst,
    input wire [31:0] fcw,
    input wire signed [(W-1):0] xi, xq,
    output reg signed [(W+1):0] yi, yq
);

// NCO de 43a
module nco #(parameter W=12) (
    input wire clk,
    input wire rst,
    input wire [31:0] fcw,
    output wire signed [(W-1):0] xi, xq
);
    // Código del módulo nco de 43a
endmodule

// Redondeo y latencia
module redondeo_y_latencia #(parameter W=12) (
    input wire clk,
    input wire rst,
    input wire signed [(W-1):0] xi, xq,
    output reg signed [(W+1):0] yi, yq
);
    always @(posedge clk)
        if (rst)
            yi <= 0;
        else
            yi <= {xi[W], xi};
    always @(posedge clk)
        if (rst)
            yq <= 0;
        else
            yq <= {xq[W], xq};
endmodule

// Mezclador complejo
module mezclador_complejo #(parameter W=12) (
    input wire clk,
    input wire rst,
    input wire [31:0] fcw,
    input wire signed [(W-1):0] xi, xq,
    output reg signed [(W+1):0] yi, yq
);
    // Instanciar módulos
    nco #(W) nco_inst (
        .clk(clk),
        .rst(rst),
        .fcw(fcw),
        .xi(xi),
        .xq(xq)
    );
    redondeo_y_latencia #(W) redondeo_inst (
        .clk(clk),
        .rst(rst),
        .xi(nco_inst.xi),
        .xq(nco_inst.xq),
        .yi(yi),
        .yq(yq)
    );

    // Calcula (xi + j·xq)·e^(−jθ): yi = xi·cos θ + xq·sen θ, yq = xq·cos θ − xi·sen θ
    always @(posedge clk)
        if (rst)
            yi <= 0;
        else
            yi <= {xi[W], xi} * nco_inst.cos - {xq[W], xq} * nco_inst.sen;
    always @(posedge clk)
        if (rst)
            yq <= 0;
        else
            yq <= {xq[W], xq} * nco_inst.cos + {xi[W], xi} * nco_inst.sen;

endmodule
