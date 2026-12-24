// Aleatorizador x^7 + x^4 + 1 en Verilog-2005: misma entidad y mismo ciclo a ciclo que aleatorizador.v.
module aleatorizador (
    input wire clk,
    input wire rst,
    input wire carga,
    input wire [6:0] semilla,
    input wire autosinc,
    input wire deshacer,
    input wire x_val,
    input wire x,
    output reg y,
    output reg y_val
);

    reg [6:0] r;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            r <= 7'b1;
            y_val <= 0;
        end else if (carga) begin
            r <= semilla;
        end else if (x_val) begin
            r <= {r[5:0], x ^ r[3] ^ r[6]};
        end else if (!autosinc && deshacer) begin
            y_val <= 1;
            r <= {r[5:0], x};
        end else begin
            y_val <= x_val & ~carga;
            r <= {r[5:0], (x ^ r[3] ^ r[6])};
        end
        y <= x ^ r[3] ^ r[6];
    end

endmodule

module tb_aleatorizador;

    reg clk;
    reg rst;
    reg carga;
    reg [6:0] semilla;
    reg autosinc;
    reg deshacer;
    reg x_val;
    reg x;
    wire y;
    wire y_val;

    // Instanciación del módulo aleatorizador
    aleatorizador uut (
        .clk(clk),
        .rst(rst),
        .carga(carga),
        .semilla(semilla),
        .autosinc(autosinc),
        .deshacer(deshacer),
        .x_val(x_val),
        .x(x),
        .y(y),
        .y_val(y_val)
    );

    // Parámetros de la señal de reloj
    parameter CLK_PERIOD = 10;
    
    initial begin
        clk = 0;
        forever #CLK_PERIOD/2 clk = ~clk;
    end

    initial begin
        // Inicialización de señales
        rst = 1;
        carga = 0;
        autosinc = 0;
        deshacer = 0;
        x_val = 0;
        semilla = 7'b0000001; // Ejemplo de semilla inicial
        
        #CLK_PERIOD * 2; // Espera una oveja completa
        rst = 0;

        #CLK_PERIOD; // Espera un ciclo de reloj

        x_val = 1;
        x = 1;
        
        #CLK_PERIOD * 5; // Espera cinco ciclos de reloj
        
        $stop;
    end
    
endmodule
