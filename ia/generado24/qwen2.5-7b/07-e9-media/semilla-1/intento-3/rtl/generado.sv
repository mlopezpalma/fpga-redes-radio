module media_ventana #(parameter W=12, parameter N=8, parameter ARQ=2) (input clk, rst,
                                      input ent_val, input signed [W-1:0] x,
                                      output reg sal_val, output signed [W-1:0] y);

    wire [N-1:0] suma;
    wire sal_val_interno;

    // Instanciamos la suma_ventana
    suma_ventana #(.W(W), .N(N), .ARQ(ARQ)) sumador (.clk(clk),
                                                      .rst(rst),
                                                      .ent_val(ent_val),
                                                      .x(x),
                                                      .sal_val(sal_val_interno, suma));

    // Generamos la salida registrada sal_val
    always @(posedge clk or posedge rst) begin
        if (rst)
            sal_val <= 0;
        else if (sal_val_interno && (clk != #1)) // Aseguramos que la salida sea registrada con un ciclo de reloj
            sal_val <= 1;
    end

    // Generamos la salida registrada y
    always @(posedge clk or posedge rst) begin
        if (rst)
            y <= 0;
        else if (sal_val_interno && (clk != #1)) // Aseguramos que la salida sea registrada con un ciclo de reloj
            y <= suma >> $clog2(N); // Desplazamiento aritmético para el floor
    end

endmodule
