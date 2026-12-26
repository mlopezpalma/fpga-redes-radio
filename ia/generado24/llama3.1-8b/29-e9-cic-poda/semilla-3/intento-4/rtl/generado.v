// Módulo cic_poda: CIC con poda de Hogenauer (29e)
module cic_poda(
    input  clk,
    input  rst,
    input  [WIN-1:0] x,      // Entrada con signo
    input  x_val,
    output reg signed [WOUT-1:0] y,  // Salida con signo
    output y_val
);

// Parámetros
parameter R = 16;
parameter N = 4;
parameter M = 1;
parameter WIN = 16;
parameter WOUT = 16;

// Modelo de la poda de Hogenauer (29e)
parameter PODA = {1, 4, 7, 10, 11, 12, 13, 14, 16};

// Integradores segmentados
reg [WOUT-1:0] a_int[0:M];
reg [WOUT-1:0] b_int[0:M];

// Peines segmentadas
reg [WOUT-1:0] a_pein[0:N-1];
reg [WOUT-1:0] b_pein[0:N-1];

// Salida
reg signed [WOUT-1:0] y_out;

always @(posedge clk) begin
    if (rst) begin
        // Reset de los integradores, peines y salida
        a_int <= 0;
        b_int <= 0;
        a_pein <= 0;
        b_pein <= 0;
        y_out <= 0;
    end else begin
        // Integración segmentada (1 a M)
        for (int i = 0; i < M+1; i++) begin
            if (i == 0) begin
                // Primer integrador: x[i] + x[i+1]
                a_int[i] <= x[i];
                b_int[i] <= x[i+1];
            end else begin
                // Integradores posteriores: a_int[i-1] + x[i]
                a_int[i] <= a_int[i-1];
                b_int[i] <= b_int[i-1] + x[i];
            end
        end

        // Peinado segmentado (1 a N)
        for (int i = 0; i < N+1; i++) begin
            if (i == 0) begin
                // Primer peine: a_int[0]
                a_pein[i] <= a_int[0];
                b_pein[i] <= b_int[0];
            end else begin
                // Peines posteriores: a_pein[i-1] + a_int[i]
                a_pein[i] <= a_pein[i-1] + a_int[i];
                b_pein[i] <= b_pein[i-1] + b_int[i];
            end

            // Poda de Hogenauer (29e)
            if (PODA[i] > 0) begin
                // Máscara para la poda
                mask = ~((1 << PODA[i]) - 1);
                a_pein[i] <= a_pein[i] & mask;
                b_pein[i] <= b_pein[i] & mask;
            end
        end

        // Salida: y_out = a_pein[N-1]
        y_out <= a_pein[N-1];
    end
end

// Compara la salida con el modelo exacto (29e)
reg [WOUT-1:0] err;

always @(posedge clk) begin
    if (rst) begin
        // Reset de la variable de error
        err <= 0;
    end else begin
        // Calcula la varianza del error frente a la salida exacta
        err <= err + ((y_out - $signed({x[N-1], 1'b0} << (WOUT - N))) ** 2);
    end

    // Verifica si la varianza del error supera la tolerancia (1.5 veces la de la teoría)
    if (err > 1.5 * (R / N)) begin
        // Error: la salida no es precisa
        $error("Error: la salida no es precisa");
    end
end

// Salida con signo
always @(posedge clk) begin
    y <= y_out;
    y_val <= ~y_out[0];
end

// Función exacta (29e)
function [WOUT-1:0] exacta([WIN-1:0] x);
  // Calcula la salida ideal en LSB de salida (real), con el retardo de los integradores segmentados
  begin
    return {x[N-1], $signed({x[N-2], 1'b0} << (WOUT - N))};
  end
endfunction

// Función bits (29e)
function [WOUT-1:0] bits(R, N, M, WIN);
  // Calcula el número de bits en los integradores y peines
  begin
    return WOUT;
  end
endfunction

// Función poda_hogenauer (29e)
function PODA poda_hogenauer(R, N, M, WIN, WOUT);
  // Calcula la máscara para la poda de Hogenauer
  begin
    return {1, 4, 7, 10, 11, 12, 13, 14, 16};
  end
endfunction

// Entrada con signo (29e)
always @(posedge clk) begin
  if (~x_val) begin
    x <= ~x;
  end else begin
    x <= x;
  end
end

initial begin
  // Inicializa la entrada con valor cero
  x = 0;
  rst = 1'b1;
  #10 rst = 1'b0;

  // Simula el comportamiento del módulo durante 100 ciclos de reloj
  for (int i = 0; i < 100; i++) begin
    #10;
  end

end
