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
    input signed [FRAC-1:0] c,
    output signed [FRAC+15:FRAC]
);

    // Filtro FIR con raíces de coseno alzado
    assign y = x * c;
endmodule

// Instancia del filtro FIR
fir #(.FRAC(14)) fir_inst (
    .x({1'b0, d[3], d[2], d[1], d[0]}), // Rellena con 00 para que la salida sea correcta
    .c({16{2'b10}}, 16'd1000000), // Coeficientes del filtro FIR (modificados para 26a)
    .y({1'b0, y_i, y_q}) // Salida del filtro FIR
);

// Módulo principal del modulador de 16-QAM
assign {i, q} = {{2'b10}, y_i, y_q};
assign iq_val = pide;

endmodule
