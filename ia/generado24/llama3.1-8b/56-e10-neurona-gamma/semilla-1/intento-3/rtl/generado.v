module neurona_gamma #(parameter N=16, BT=10) (
    input clk,
    input rst,
    input ent_val,
    input pri,
    input ult,
    input [N-1:0] x,
    input [N-1:0] w,
    input [BT-1:0] umbral,
    input neg,
    output reg val_sal,
    output reg h,
    output reg [BT-1:0] cuenta
);

// Registros para almacenar el valor de salida y la cuenta.
reg [N-1:0] pc;

// Procesador de la neurona.
always @(posedge clk) begin
    // Reset síncrono activo a nivel alto.
    if (rst)
        pc <= {N{1'b0}};
    else if (ent_val) begin
        // Suma el popcount de XNOR(x, w).
        reg [N-1:0] tmp;
        for (integer i = N-1; i >= 0; i--)
            if (~x[i] ^ ~w[i])
                tmp[N-1-i] = 1;
        pc <= pc + tmp;
    end

    // Actualiza la salida y la cuenta según el valor de ult.
    if (ult)
        h <= (neg == 0) ? (pc >= umbral[BT-1]) : (pc <= umbral[BT-1]);
        cuenta <= (neg == 0) ? umbral : {BT{1'b0}};
    end

    // Borra el contador cuando se activa pri.
    if (pri)
        pc <= {N{1'b0}};

end

// Registra la salida y la cuenta en cada ciclo de reloj.
always @(posedge clk) begin
    val_sal <= h;
end

endmodule
