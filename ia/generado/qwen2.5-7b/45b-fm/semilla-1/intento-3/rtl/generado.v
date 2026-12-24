module fm_discriminador #(
    parameter W=16,
    parameter F=8,
    parameter ALFA=5240
) (
    input logic clk, rst,
    input logic [W-1:0] val_sal,
    output logic [W-1:0] audio,
    output logic [F-1:0] frec,
    output logic [W-1:0] modulo
);

logic [W-1:0] z_anterior;
logic [2*W-1:0] acc;
logic valid;

cordic_vector #(
    .W(W),
    .N(16)
) cordic (
    .clk(clk),
    .rst(rst),
    .val_sal(val_sal),
    .d(z_anterior - z_anterior), // d es una señal interna, no un port del CORDIC
    .valid(valid)
);

always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        z_anterior <= '0;
        acc <= '0;
    end else if (valid) begin
        logic [W-1:0] d = val_sal - z_anterior;
        for (integer i=0; i<21; i=i+1) begin
            acc <= (((d << F) - acc) * ALFA + 32'd10000) >> 16; // Corrección de constante binaria
        end
        audio <= (acc + 8'd1000) >> F;
        z_anterior <= val_sal;
    end
end

assign frec = d[7:0]; // Asignación correcta de frecuencia
assign modulo = cordic.modulo; // Asignación correcta del módulo

endmodule
