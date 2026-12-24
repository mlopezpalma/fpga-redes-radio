module costas #(
    parameter W = 12,
    parameter GP = 14,
    parameter GI = 8
)(
    input clk,
    input rst,
    input signed [W-1:0] qpsk_i,
    input signed [W-1:0] qpsk_q,
    output reg signed [W+15:0] sal_i,
    output reg signed [W+15:0] sal_q,
    output reg signed [W+15:0] err,
    output reg signed [31:0] fcw_r
);

// Etapa 1: cuatro productos ent·cos y ent·sen
reg signed [W-1:0] ppi, pqs;
reg signed [W-1:0] pqc, pis;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        ppi <= 0;
        pqs <= 0;
        pqc <= 0;
        pis <= 0;
    end else begin
        ppi <= qpsk_i * fcw_r[W-1:0];
        pqs <= qpsk_q * fcw_r[W-1:0];
        pqc <= qpsk_q * fcw_r[W+31:W+16];
        pis <= qpsk_i * fcw_r[W+31:W+16];
    end
end

// Etapa 2: sal_i = (pii+pqs)[W+15:15], sal_q = (pqc−pis)[W+15:15]
always @(posedge clk or posedge rst) begin
    if (rst) begin
        sal_i <= 0;
        sal_q <= 0;
    end else begin
        sal_i <= ppi + pqs;
        sal_q <= pqc - pis;
    end
end

// Etapa 3: err = sgn(sal_i)·sal_q − qpsk·sgn(sal_q)·sal_i con sgn(0) = +1
always @(posedge clk or posedge rst) begin
    if (rst) begin
        err <= 0;
    end else begin
        err <= $signed(sal_i) * sal_q - qpsk_i * $signed(sal_q) * sal_i;
    end
end

// Etapa 4: frec += err<<<GI y fcw_r = fcw0 + (err<<<GP) + frec (frec anterior)
reg signed [31:0] freq;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        freq <= 0;
    end else begin
        freq <= freq + err << GI;
    end
end

assign fcw_r = freq[31:GP+16] + {GP{1'b0}} * err + freq[GP+15:0];

endmodule

module nco #(
    parameter N = 32,
    parameter P = 12,
    parameter A = 16
)(
    input clk,
    input rst,
    output reg signed [N-1:0] fcw
);

reg signed [A-1:0] a, b;
reg signed [P-1:0] p;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        a <= 0;
        b <= 0;
        p <= 0;
    end else begin
        a <= {a[P-2:0], 1'b0};
        b <= {b[A-2:0], 1'b0};
        p <= p + 1;
        if (p == P) begin
            fcw <= {fcw[N-A-1:N-P], a, fcw[N-P-1:N-2*P], b};
            p <= 0;
        end
    end
end

endmodule

// Instancia del módulo nco dentro de costas
module top (
    input clk,
    input rst,
    input signed [W-1:0] qpsk_i,
    input signed [W-1:0] qpsk_q,
    output reg signed [W+15:0] sal_i,
    output reg signed [W+15:0] sal_q,
    output reg signed [W+15:0] err,
    output reg signed [31:0] fcw_r
);

// Parámetros para nco
parameter N = 32, P = 12, A = 16;

// Módulos internos
costas #(.W(W), .GP(GP), .GI(GI)) costas_inst (
    .clk(clk),
    .rst(rst),
    .qpsk_i(qpsk_i),
    .qpsk_q(qpsk_q),
    .sal_i(sal_i),
    .sal_q(sal_q),
    .err(err),
    .fcw_r(fcw_r)
);

nco #(.N(N), .P(P), .A(A)) nco_inst (
    .clk(clk),
    .rst(rst),
    .fcw(fcw_r)
);

endmodule
