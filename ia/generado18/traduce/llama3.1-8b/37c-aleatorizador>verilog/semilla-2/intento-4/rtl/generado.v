module aleatorizador (
    input clk,
    input rst,
    input carga,
    input [6:0] semilla,
    input autosinc,
    input deshacer,
    input x_val,
    input x,
    output reg y,
    output reg y_val
);

reg [7:0] r;
wire t, sal, entra;

always @(posedge clk)
begin
    if (rst == 1'b1) begin
        r <= 8'd31; // En VHDL-2008 '1' equivalente a 8'd31 en Verilog-2005
        y_val <= 0;
        y <= 0;
    end else begin
        t = r[3] ^ r[7];
        sal = x ^ t;
        if (autosinc == 1'b0) begin
            entra = t;
        end else if (deshacer == 1'b1) begin
            entra = x;
        end else begin
            entra = sal;
        end
        if (carga == 1'b1) begin
            r <= semilla;
        end else if (x_val == 1'b1) begin
            r[6:0] = r[6:0];
            r[7] = entra;
        end
        y_val = x_val & ~carga;
        y = sal;
    end
end

initial begin
    $readmemh("aleatorizador.hex", r);
end

always #(10) clk = !clk; // Sincronizar el reloj
initial begin
    #1000 rst = 1'b0; // Esperar un poco para que la sincronización se complete
    #1000 rst = 1'b1;
end
endmodule
