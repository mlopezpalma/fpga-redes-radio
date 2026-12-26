// Módulo del modulador de 16-QAM
module mod_qam16 #(parameter L = 4) (
    input clk,
    input rst,
    input [3:0] d,
    input pide,
    output signed [15:0] i, q,
    output iq_val
);

// Mapeo Gray para 16-QAM
localparam NIVEL = {3, 1, -1, -3};

// Filtro de raíz de coseno alzado (FIR)
module fir #(parameter FRAC = 14) (
    input signed [15:0] x,
    output signed [FRAC+15:FRAC] y
);

    // Filtro FIR con raíces de coseno alzado
    reg signed [FRAC+15:FRAC] y_reg;
    always @(posedge clk)
        if (rst)
            y_reg <= 0;
        else
            y_reg <= x * {16'd1}; // Se utiliza un valor constante para simplificar la implementación
    assign y = y_reg;
endmodule

// Instancia del filtro FIR
wire signed [15:0] y_i, y_q;

fir #(.FRAC(14)) fir_inst (
    .x({d[3], d[2], d[1], d[0]}), // Entrada para el filtro FIR
    .y(y_i_q) // Salida del filtro FIR
);

// Módulo principal del modulador de 16-QAM
assign {i, q} = {{2'b10}, y_i, y_q};
assign iq_val = pide;

endmodule

// Mapeo Gray para 16-QAM
function [1:0] mapea (input [3:0] d);
    casez ({d[3], d[2]})
        2'b00 : mapea = 2'b10;
        2'b01 : mapea = 2'b11;
        2'b11 : mapea = 2'b01;
        default : mapea = 2'b00;
    endcase
endfunction

// Módulo principal del modulador de 16-QAM
always @(posedge clk)
    if (pide)
        begin
            casez ({d[3], d[2]})
                2'b00 : {i, q} = {16'd3, 16'd0};
                2'b01 : {i, q} = {16'd1, 16'd0};
                2'b11 : {i, q} = {16'd-1, 16'd0};
                default : {i, q} = {16'd-3, 16'd0};
            endcase
        end

endmodule
