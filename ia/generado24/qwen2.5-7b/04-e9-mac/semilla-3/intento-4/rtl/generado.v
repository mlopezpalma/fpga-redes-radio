module mac #(parameter W=16, parameter G=8, parameter FO=15) (
    input wire clk,
    input wire rst,
    input wire val,
    input wire ult,
    input wire signed [W-1:0] a,
    input wire signed [W-1:0] b,
    output reg val_sal,
    output reg signed [W-1:0] y,
    output reg desb
);
    reg signed [2*W+G-1:0] acc;
    reg signed [2*W+G-1:0] prod;
    reg signed [W-1:0] mask = 1 << (2 * W - FO - 1);

    always @(posedge clk) begin
        if (rst) begin
            val_sal <= 0;
            y <= 0;
            desb <= 0;
            acc <= 0;
        end else if (val && !ult) begin
            prod <= a * b;
            acc <= acc + prod;
        end else if (ult) begin
            prod <= a * b;
            acc <= acc + prod;
            if (acc >= mask || acc < -mask) desb <= 1;
            y <= {W{1'b0}} + (acc >> (2 * W - FO));
            val_sal <= 1;
        end else begin
            val_sal <= 0;
        end
    end

endmodule

module tb_mac;

    // Parámetros del MAC
    parameter W = 16;
    parameter G = 8;
    parameter FO = 15;

    // Entradas y salidas
    reg clk;
    reg rst;
    reg val;
    reg ult;
    reg signed [W-1:0] a, b;
    wire val_sal;
    wire signed [W-1:0] y;
    wire desb;

    // Instanciación del MAC
    mac #(.W(W), .G(G), .FO(FO)) uut (
        .clk(clk),
        .rst(rst),
        .val(val),
        .ult(ult),
        .a(a),
        .b(b),
        .val_sal(val_sal),
        .y(y),
        .desb(desb)
    );

    // Generación del reloj
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Inicialización de las señales
    initial begin
        rst = 1;
        val = 0;
        ult = 0;
        a = 0;
        b = 0;
        #20; // Esperamos hasta que el reset termine
        rst = 0;
    end

    // Testbench de prueba
    initial begin
        // Prueba aleatoria
        for (integer i=0; i<200; i=i+1) begin
            integer n, m;
            n = $random() % 256 + 1;
            m = 1 << ($random() % 4);
            a = -m + $random() * (2*m);
            b = -m + $random() * (2*m);
            val = 1;
            ult = 0;
            #3; // Esperamos un ciclo para asegurar que el valor se aplique
            val = 0;
            #5; // Esperamos un ciclo para terminar la operación
        end

        // Prueba de saturación
        a = -1 << (W-1);
        b = -1 << (W-1);
        for (integer i=0; i<256; i=i+1) begin
            val = 1;
            ult = 0;
            #3; // Esperamos un ciclo para asegurar que el valor se aplique
        end
        val = 1;
        b = 1 << (W-1);
        for (integer i=0; i<3; i=i+1) begin
            val = 1;
            ult = 1;
            #3; // Esperamos un ciclo para asegurar que el valor se aplique
        end

        // Finalizamos la simulación
        $stop;
    end

endmodule
