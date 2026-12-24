// NCO.v: módulo de generador de frecuencia (NCO) 38a.

module nco(
    input clk,
    input rst,

    // configuración
    input [WX-1:0] fcw,

    // salida
    output reg signed [WA-1:0] s, c
);

// tabla cuadrada de seno y coseno
reg signed [WA-1:0] tabla_s[WX:0], tabla_c[WX:0];
initial begin
    for (int i = 0; i <= WX; i++) begin
        tabla_s[i] = sin(i * 2.0 * 3.14159265358979323846 / WX);
        tabla_c[i] = cos(i * 2.0 * 3.14159265358979323846 / WX);
    end
end

// salida
always @(posedge clk)
begin
    if (rst)
        begin
            s = 0;
            c = 0;
        end
    else
        begin
            s <= tabla_s[fcw];
            c <= tabla_c[fcw];
        end
end

// función para calcular la frecuencia de salida en bits
function [WX-1:0] fcw_de(input real f_d, input real fs, input integer n);
    return $signed($clog2(f_d / fs * (1 << n))) % (1 << n);
endfunction

endmodule

// CIC.v: módulo de filtro de frecuencia de paso bajo (CIC) 24a.

module cic(
    input clk,
    input rst,

    // entrada
    input signed [WM-1:0] mi, mq,

    // configuración
    parameter R = 16;
    parameter NC = 4;

    // salida
    output reg signed [WM-1:0] ci, cq
);

// registro para el conteo de muestras
reg [R-1:0] count;
always @(posedge clk)
begin
    if (rst)
        begin
            count = 0;
        end
    else
        begin
            count <= count + 1;
        end
end

// salida
always @(posedge clk)
begin
    if (count >= R)
        begin
            ci = mi;
            cq = mq;
        end
end

endmodule

// FIR.v: módulo de filtro de frecuencia de paso bajo (FIR) 21a.

module fir(
    input clk,
    input rst,

    // entrada
    input signed [WM-1:0] mi, mq,

    // configuración
    parameter NF = 21;
    parameter WA = 36;

    // coeficientes del filtro
    input signed [WA-1:0] coef[NF-1:0],

    // salida
    output reg signed [WM-1:0] fi, fq
);

// registro para el conteo de muestras
reg [NF-1:0] count;
always @(posedge clk)
begin
    if (rst)
        begin
            count = 0;
        end
    else
        begin
            count <= count + 1;
        end
end

// salida
always @(posedge clk)
begin
    if (count >= NF)
        begin
            fi = mi * coef[0];
            fq = mq * coef[0];
        end
end

endmodule

// DDC.v: módulo de conversor de frecuencia digital (DDC) 39a.

module ddc(
    input clk,
    input rst,

    // entrada del ADC
    input [WX-1:0] x,

    // salida del NCO
    output reg signed [WA-1:0] y_i, y_q,

    // estado del CIC
    output reg signed [WM-1:0] c_val,
    output reg mi, mq,

    // salida del FIR
    output reg signed [WM-1:0] f_val,
    output reg y_val,

    // configuración
    input [WX-1:0] fcw
);

// NCO (38a)
wire signed [WA-1:0] s_, c_;
nco #(
    .N(32),
    .P(12),
    .A(16)
) nco_inst (
    .clk(clk),
    .rst(rst),
    .fcw(fcw),
    .s(s_),
    .c(c_)
);

// mezclador
wire signed [WM-1:0] mi_, mq_;
always @(posedge clk)
begin
    if (rst)
        begin
            mi_ = 0;
            mq_ = 0;
        end
    else
        begin
            mi_ = ((x & c_) + (1 << (WX+15-WM))) >> (WX+15-WM);
            mq_ = (- (x & s_) + (1 << (WX+15-WM))) >> (WX+15-WM);
        end
end

// CIC (24a)
wire signed [WM-1:0] ci, cq;
cic #(
    .R(16),
    .NC(4)
) cic_inst (
    .clk(clk),
    .rst(rst),
    .mi(mi_),
    .mq(mq_),
    .ci(ci),
    .cq(cq)
);

// FIR (21a)
wire signed [WM-1:0] fi, fq;
fir #(
    .NF(21),
    .WA(36)
) fir_inst (
    .clk(clk),
    .rst(rst),
    .mi(mi_),
    .mq(mq_),
    .fi(fi),
    .fq(fq)
);

// salida
always @(posedge clk)
begin
    if (rst)
        begin
            y_val = 0;
            f_val = 0;
            y_i = 0;
            y_q = 0;
        end
    else
        begin
            y_val = 1'b1;
            f_val = fi[1];
            y_i = fi[2];
            y_q = fq[2];
        end
end

// retraso para alinear con la fase del NCO
reg signed [WM-1:0] y_i_re, y_q_re;
always @(posedge clk)
begin
    if (rst)
        begin
            y_i_re = 0;
            y_q_re = 0;
        end
    else
        begin
            if ((s_ >> WA) == fcw)
                begin
                    y_i_re <= fi[2];
                    y_q_re <= fq[2];
                end
        end
end

// salida retrasada
always @(posedge clk)
begin
    if (rst)
        begin
            y_val = 0;
            f_val = 0;
            y_i = 0;
            y_q = 0;
        end
    else
        begin
            y_val = y_val & (~y_val);
            f_val = f_val & (~f_val);
            y_i = y_i_re[3];
            y_q = y_q_re[3];
        end
end

// CIC (24a)
assign c_val = ci;

endmodule
