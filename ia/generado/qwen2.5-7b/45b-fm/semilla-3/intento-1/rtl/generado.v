module fm_discriminador #(parameter W=16, parameter F=8, parameter ALFA=5240) (
    input wire clk,
    input wire rst,
    input wire [W-1:0] x_sal,
    output reg [W-1:0] audio,
    output reg [F-1:0] frec,
    output reg [W-1:0] modulo,
    output reg val_sal
);
    reg [W-1:0] z_anterior;
    reg [W-1:0] acc;
    wire [W-1:0] d;
    wire val_cordic;
    cordic_vector #(W, 16, 4) cordic (
        .clk(clk),
        .rst(rst),
        .val_in(val_sal),
        .x(x_sal),
        .z(z_anterior),
        .d(d),
        .val_out(val_cordic)
    );
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            z_anterior <= 0;
            acc <= 0;
            val_sal <= 0;
            audio <= 0;
            frec <= 0;
            modulo <= 0;
        end else if (val_cordic) begin
            for (integer i = 0; i < 21; i = i + 1) begin
                acc <= ((acc << F - 1) + (((d << F) - acc) * ALFA)) >> 16;
            end
            audio <= (acc + 2**(F-1)) >> F;
            frec <= d;
            modulo <= x_sal;
        end
    end
endmodule
