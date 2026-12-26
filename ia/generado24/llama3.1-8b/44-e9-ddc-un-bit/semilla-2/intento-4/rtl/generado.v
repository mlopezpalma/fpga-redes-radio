// Módulo DDC de 44a para una entrada de un bit
module ddc1(
    input clk,
    input rst_n,
    input [31:0] fcw,
    input b,
    output signed [WM-1:0] y_i,
    output signed [WM-1:0] y_q,
    output reg y_val
);

// Constantes
parameter R = 16;
parameter NC = 4;
parameter WM = 18;
parameter WA = 36;

// Reutilizando el modelo de NCO de 43a
wire signed [WA-1:0] s_, c_;
assign {s_[WA-2:0], c_[WA-2:0]} = nco(
    .clk(clk),
    .rst_n(rst_n),
    .fcw(fcw),
    .wm(WA)
);

// Calculando mi y mq sin multiplicadores en el mezclador
wire signed [WM-1:0] mi, mq;
generate
    for (genvar i = 0; i < WM; i++) begin
        assign mi[i] = (b && c_[i]) ? 4'd1 : (b && ~c_[i]) ? -4'd1 : 0;
        assign mq[i] = (~b && s_[i]) ? -4'd1 : (b && s_[i]) ? 4'd1 : 0;
    end
endgenerate

// Reutilizando el modelo de CIC de 29a
wire signed [WM-1:0] ci, cq;
cic_dec cic(
    .clk(clk),
    .rst_n(rst_n),
    .mi(mi),
    .mq(mq),
    .r(R),
    .nc(NC),
    .wm(WM)
);

// Reutilizando el modelo de FIR de 26a
wire signed [WM-1:0] y_i_fir, y_q_fir;
fir_ts fir(
    .clk(clk),
    .rst_n(rst_n),
    .ci(ci),
    .cq(cq),
    .coef(COEF)
);

// Asignando los resultados
assign {y_q[WM-1:0], y_i[WM-1:0]} = {y_q_fir, y_i_fir};
assign y_val = (|y_i) || (~|y_q);

endmodule

// Módulos reutilizados
module nco(
    input clk,
    input rst_n,
    input [31:0] fcw,
    output signed [WA-1:0] s_,
    output signed [WA-1:0] c_
);
    // Código del modelo de NCO de 43a
endmodule

module cic_dec(
    input clk,
    input rst_n,
    input signed [WM-1:0] mi,
    input signed [WM-1:0] mq,
    input r,
    input nc,
    output signed [WM-1:0] ci,
    output signed [WM-1:0] cq
);
    // Código del modelo de CIC de 29a
endmodule

module fir_ts(
    input clk,
    input rst_n,
    input signed [WM-1:0] ci,
    input signed [WM-1:0] cq,
    input coef, // Se ha agregado la propiedad 'input' a esta línea.
    output signed [WM-1:0] y_i_fir,
    output signed [WM-1:0] y_q_fir
);
    // Código del modelo de FIR de 26a
endmodule

// Constante COEF
parameter COEF = "ddc_comp.hex";
