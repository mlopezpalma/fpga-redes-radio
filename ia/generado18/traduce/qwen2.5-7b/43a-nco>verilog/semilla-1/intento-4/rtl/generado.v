module nco #(parameter N=32, parameter P=12, parameter A=16) (
    input clk,
    input rst,
    input [N-1:0] fcw,
    output reg [A-1:0] seno,
    output reg [A-1:0] coseno
);

localparam M = P - 2;
typedef bit [A-2:0] tabla_t;

tabla_t TABLA[0:2**M-1];

initial begin
    integer k;
    for (k=0; k<2**M; k=k+1) begin
        // Convertir el valor real a un entero y luego a un bitvector
        TABLA[k] = $signed({{A-3{1'b0}}, $unsigned($realtype(sin(M_PI / 2.0 * (k + 0.5) / 2**M)))});
    end
end

reg [N-1:0] fase;
reg [M-1:0] dir_s, dir_c;
reg neg_s, neg_c;
wire [A-2:0] ms, mc;
wire ns, nc;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        fase <= 0;
    end else begin
        fase <= fase + fcw;
    end
end

assign ps = {~fase[N-1:N-P], fase[N-P:0]};
assign pc = {~ps[M-1:M-P], ps[M-P:0]};

always_comb begin
    // Calcular la dirección y el signo
    dir_s = ~ps[M-1:M-P] & ps[M-2] | ps[M-1:M-P];
    dir_c = ~pc[M-1:M-P] & pc[M-2] | pc[M-1:M-P];
    neg_s = ps[P-1];
    neg_c = pc[P-1];
end

assign ms = TABLA[ps[M-1:M]];
assign mc = TABLA[pc[M-1:M]];

assign ns = neg_s;
assign nc = neg_c;

always_comb begin
    if (ns) seno = -{1'b0, ms};
    else     seno =  {1'b0, ms};
    if (nc) coseno = -{1'b0, mc};
    else    coseno =  {1'b0, mc};
end

endmodule
