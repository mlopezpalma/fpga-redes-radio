module mezclador_iq #(parameter W=12) (
    input wire clk,
    input wire rst,
    input wire signed [W-1:0] x,
    output reg signed [W+1:0] i,
    output reg signed [W+1:0] q,
    input wire nco_coseno,
    input wire nco_seno
);
    reg signed [W+1:0] x_reg;
    reg signed [W+1:0] i_reg, q_reg;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            x_reg <= 0;
            i_reg <= 0;
            q_reg <= 0;
        end else begin
            x_reg <= x << 1; // Retrasar x en 4 ciclos, lo que equivale a multiplicarlo por coseno y seno del NCO
            i_reg <= (x_reg * nco_coseno + 2**(W+1)) >> (W+1);
            q_reg <= ((2**(W+1) - x_reg) * nco_seno + 2**(W+1)) >> (W+1);
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            i <= 0;
            q <= 0;
        end else begin
            i <= i_reg after 3; // Latencia de 6 ciclos
            q <= q_reg after 3;
        end
    end
endmodule

module nco #(
    parameter N=32, P=12, A=16, LATENCIA=4
) (
    input wire clk,
    input wire rst,
    input wire signed [P-1:0] fcw,
    output reg signed [A-1:0] coseno,
    output reg signed [A-1:0] seno
);
    // Implementación simplificada del NCO, solo para fines ilustrativos
    reg signed [A-1:0] phi;
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            phi <= 0;
            coseno <= 0;
            seno <= 0;
        end else begin
            // Simulación de cálculo del NCO, en una implementación real se usaría un LUT o fórmulas trigonométricas
            phi <= (phi + fcw) & ((1 << A) - 1);
            coseno <= $signed({{A-P-1{1'b0}}, (phi >> P)});
            seno <= $signed({{A-P-1{1'b0}}, ({phi, 1'b0}) >> (P+1)});
        end
    end
endmodule

// Prueba del mezclador_iq con nco
module tb_mezclador_iq;
    reg clk, rst;
    wire signed [W-1:0] x;
    reg signed [W+1:0] i_ref, q_ref;
    
    // Instanciación de NCO
    nco #(.N(32), .P(W), .A(A), .LATENCIA(LATENCIA)) nco_inst (
        .clk(clk),
        .rst(rst),
        .fcw(x),  // En este caso, fcw es x para simplificar la prueba
        .coseno(i_ref),
        .seno(q_ref)
    );
    
    // Instanciación del mezclador_iq
    mezclador_iq #(.W(W)) mezclador_inst (
        .clk(clk),
        .rst(rst),
        .x(x),
        .i_reg(i_ref),
        .q_reg(q_ref),
        .nco_coseno(i_ref),
        .nco_seno(q_ref)
    );
    
    initial begin
        clk = 0;
        rst = 1;
        #5;
        rst = 0;
        x = -2048; // Inicialización con un valor extremo para probar el redondeo
        repeat (6) @(posedge clk);
        for (int k=0; k<300; k=k+1) begin
            if (k%2==0)
                x = 2047;
            else
                x = -2048;
            #5;
        end
    end
    
    always #5 clk = ~clk;
endmodule
