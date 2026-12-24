module aleatorizador (
    input clk,
    input rst,
    input carga,
    input [6:0] semilla,
    input autosinc,
    input deshacer,
    input x_val,
    input x,
    output y,
    output reg y_val
);
reg [6:0] r;
reg t, sal; // Declarar como reg

reg entra;

wire temp_y; // Declarar como wire

always @(posedge clk)
begin
    if (rst == 1'b1) begin
        r <= 7'b1111111;
        y_val <= 1'b0;
        entra <= 1'b0; // Inicializar la señal de entrada
    end else begin
        t <= r[3] ^ r[6]; // Asignar valor a t
        sal <= x ^ t; // Asignar valor a sal
        if (~autosinc) begin
            entra <= t;
        end else if (deshacer == 1'b1) begin
            entra <= x;
        end else begin
            entra <= sal;
        end
        if (carga == 1'b1) begin
            r <= semilla;
        end else if (x_val == 1'b1) begin
            r[5:0] <= r[6:1];
            r[6] <= t; // Asignar a la entrada en lugar de sal
        end
        y_val <= x_val & ~carga;
    end
    temp_y <= sal; // Asignar valor temporal
end

assign y = temp_y; // Asignar valor final

initial begin
    $readmemh("aleatorizador.hex", r);
end
endmodule
