module fm_discriminador #(parameter W=16, parameter F=8, parameter ALFA=5240) (
    input wire clk,
    input wire rst,
    input wire [W-1:0] x_sal,
    output reg [F-1:0] audio,
    output reg [7:0] frec,
    output reg [W-1:0] modulo
);
reg [W-1:0] z_anterior;
reg [W-1:0] acc;
reg valid;
wire [W-1:0] val_sal;
cordic_vector #(W, 8, 4) cordic (
    .clk(clk),
    .rst(rst),
    .x(x_sal),
    .valid(valid),
    .val(val_sal)
);

always @(posedge clk or posedge rst) begin
    if (rst) begin
        z_anterior <= 0;
        acc <= 0;
        valid <= 0;
    end else if (valid && !rst) begin
        reg [W-1:0] d;
        integer i;

        for (i = 0; i < 8; i = i + 1) begin
            d = val_sal - z_anterior;
            acc <= ((acc << F) - acc) * ALFA / 65536 + 2**15;
            z_anterior <= val_sal;
        end

        audio <= (acc + 2**(F-1)) >> F;
        frec <= d[F-1:0];
        modulo <= x_sal;
    end
end
endmodule
