module costas #(parameter W = 12, GP = 14, GI = 8)
(
    input   wire rst,
    input   wire clk,
    input   wire ent_cos,
    input   wire ent_sen,
    output  reg [W-1:0] sal_i,
    output  reg [W-1:0] sal_q,
    output  reg err,
    output  reg fcw_r
);

reg [31:0] frec;
reg [15:0] qpsk;

// Etapa 1: cuatro productos ent·cos y ent·sen
reg [W*2-1:0] pii, pqs, pqc, pis;
assign pii = {<W{ent_cos}} * {<W{ent_sen}};
assign pqs = {<W{ent_sen}} * {<W{ent_cos}};
assign pqc = {<W{ent_cos}} * {<W{ent_cos}};
assign pis = {<W{ent_sen}} * {<W{ent_sen}};

// Etapa 2: sal_i y sal_q
reg [W+15:0] temp;
always @* begin
    temp = (pii + pqs)[W+15:0];
    sal_i = temp[W-1:0];
    sal_q = temp[W+15:16];
end

// Etapa 3: err
reg [31:0] sgn;
always @* begin
    if (sal_q == 0)
        sgn = 32'd1;
    else
        sgn = {<31{sal_i}};
end
assign err = (sgn * sal_q) - qpsk * (sgn * sal_i);

// Etapa 4: frec y fcw_r
reg [15:0] err_gp, err_gi;
always @* begin
    err_gp = {<GP{err}};
    err_gi = {<GI{err}};
end
assign frec += err_gi;
assign fcw_r = fcw0 + (err_gp) + frec;

// Instancia NCO
nco #(parameter N = 32, P = 12, A = 16)
inst_nco (
    .rst(rst),
    .clk(clk),
    .fcw(fcw_r),
    .sal(sal_i[W-1:0]),
    .qpsk(qpsk)
);

endmodule
