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
assign pii = ent_cos * {<W-1{ent_sen}};
assign pqs = ent_sen * {<W-1{ent_cos}};
assign pqc = ent_cos * {<W-1{ent_cos}};
assign pis = ent_sen * {<W-1{ent_sen}};

// Etapa 2: sal_i y sal_q
assign sal_i = (pii + pqs)[W+15:15];
assign sal_q = (pqc - pis)[W+15:15];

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
