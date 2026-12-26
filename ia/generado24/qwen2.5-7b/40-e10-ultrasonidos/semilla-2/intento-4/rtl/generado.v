module ultrasonidos #(
    parameter T_DISP = 10, // 10 µs de disparo
    parameter PERIODO = 60, // Una medida cada 60 ms
    parameter TMAX = 25, // 25 ms de eco: fuera de alcance
    parameter M = 347968, // M calculado para F_CLK = 27 MHz y S = 20
    parameter S = 20
) (
    input wire clk,
    input wire rst,
    input wire disparo,
    output reg val_sal,
    output reg [15:0] dist_mm,
    input wire eco
);
    // Biestable para sincronizar ECHO
    reg [15:0] biestable_a, biestable_b;
    always @(posedge clk or posedge rst) begin
        if (rst)
            biestable_a <= 0;
        else if (eco)
            biestable_a <= ~biestable_a;
    end

    always @(posedge clk or posedge rst) begin
        if (rst)
            biestable_b <= 0;
        else if (eco)
            biestable_b <= ~biestable_b;
    end

    // Contador de ciclos de ECHO alto
    reg [15:0] contador;
    always @(posedge clk or posedge rst) begin
        if (rst || eco)
            contador <= 0;
        else if (!eco && biestable_a == biestable_b)
            contador <= contador + 1;
    end

    // Generador de disparo
    reg [31:0] ciclo_disparo;
    always @(posedge clk or posedge rst) begin
        if (rst)
            ciclo_disparo <= 0;
        else if (!disparo && ciclo_disparo < T_DISP * PERIODO - 1)
            ciclo_disparo <= ciclo_disparo + 1;
        else
            ciclo_disparo <= 0;
    end

    // Generador de salida válida
    always @(posedge clk or posedge rst) begin
        if (rst || !val_sal)
            val_sal <= 0;
        else if (ciclo_disparo == T_DISP * PERIODO - 1 && contador < TMAX)
            val_sal <= 1;
        else
            val_sal <= 0;
    end

    // Cálculo de distancia en mm
    always @(posedge clk or posedge rst) begin
        if (rst || !val_sal)
            dist_mm <= 65535; // Valor de fuera de alcance
        else if (ciclo_disparo == T_DISP * PERIODO - 1 && contador < TMAX)
            dist_mm <= (contador * M + (1 << (S - 1))) >> S;
        else
            dist_mm <= 65535; // Valor de fuera de alcance
    end

endmodule
