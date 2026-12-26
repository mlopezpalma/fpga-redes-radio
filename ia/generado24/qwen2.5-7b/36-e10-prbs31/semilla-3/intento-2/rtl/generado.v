module envoltorio_prbs31 (
    input wire clk,
    input wire rst,
    input wire gen_en,
    input wire [3:0] inyecta,
    output reg [15:0] gen,
    input wire chk_val,
    output reg [15:0] chk,
    output reg [15:0] err_pal,
    output reg [31:0] errores
);

parameter N = 31;
parameter T = 28;
parameter W = 16;

wire [W-1:0] prbs_gen;
wire [W-1:0] prbs_chk;
reg [W-1:0] err;
integer i;

// Instanciación del PRBS
prbs36c #(.N(N), .T(T), .W(W)) prbs (
    .clk(clk),
    .rst(rst),
    .gen_en(gen_en),
    .in(jejenera(inyecta)),
    .out(prbs_gen)
);

// Comprobación de errores
always @(posedge clk or posedge rst) begin
    if (rst) begin
        chk <= 16'b0;
        err_pal <= 16'b0;
        errores <= 32'b0;
    end else begin
        if (chk_val && gen_en) begin
            chk <= prbs_gen;
            for (i = 0; i < 4; i = i + 1) begin : loop_err_inj
                case (inyecta[i])
                    1: err = {W{1'b1}} - chk - prbs_gen;
                    default: err = 16'b0;
                endcase
                if (err != 0) begin
                    err_pal <= err;
                    errores[8*i +: 9] <= 9'd1;
                end
            end
        end else if (~gen_en && chk_val) begin
            if ({chk, chk} == {W{1'b1}} - prbs_gen) begin
                errores[32] <= 1;
            end else begin
                err_pal <= {W{1'b1}} - chk - prbs_gen;
                errores[8*4 +: 9] <= 9'd1;
            end
        end
    end
end

// Generación de la secuencia de PRBS
function [W-1:0] jejenera(input [3:0] inyecta);
    case (injecta)
        4'b0000: return {W{1'b0}};
        4'b0001: return {5{1'b1}, 1'b0};
        4'b0010: return {6{1'b1}, 1'b0};
        4'b0011: return {7{1'b1}, 1'b0};
        4'b0100: return {8{1'b1}, 1'b0};
        4'b0101: return {9{1'b1}, 1'b0};
        4'b0110: return {10{1'b1}, 1'b0};
        4'b0111: return {11{1'b1}, 1'b0};
        4'b1000: return {12{1'b1}, 1'b0};
        4'b1001: return {13{1'b1}, 1'b0};
        4'b1010: return {14{1'b1}, 1'b0};
        4'b1011: return {15{1'b1}, 1'b0};
        4'b1100: return {16{1'b1}, 1'b0};
        4'b1101: return {17{1'b1}, 1'b0};
        4'b1110: return {18{1'b1}, 1'b0};
        4'b1111: return {19{1'b1}, 1'b0};
    endcase
endfunction

// Verificación del contador de errores
always @(posedge clk or posedge rst) begin
    if (rst) begin
        gen <= 16'b0;
    end else if (gen_en && inyecta != 4'b0000) begin
        gen <= jejenera(inyecta);
    end
end

// Contador de unos
always @(posedge clk or posedge rst) begin
    if (rst) begin
        errores[31] <= 1;
    end else begin
        integer j;
        for (j = 0; j < 2000; j = j + 1) begin : loop_unos
            if (prbs_gen[j*16 +: 16] == 16'b1) begin
                errores[31] <= errores[31] + 1;
            end
        end
    end
end

endmodule
