module fm_discriminador(
    input  wire clk,
    input  wire rst,
    input  wire [W-1:0] x_sal,
    output wire [F-1:0] frec,
    output wire [F-1:0] audio,
    input  wire valid_in,
    output wire valid_out
);

    parameter W = 16;
    parameter F = 8;
    parameter ALFA = 5240;

    reg [W-1:0] z_sal;
    reg [F-1:0] acc;

    cordic_vector #(
        .W(W),
        .M(16),
        .N(4)
    ) cordic_vector_inst (
        .clk(clk),
        .rst(rst),
        .x(x_sal),
        .y(),
        .z(z_sal),
        .val_ent(valid_in),
        .valid_out()
    );

    always @(posedge clk) begin
        if (rst) begin
            acc <= 0;
            z_sal <= 0;
        end else begin
            // Procesa cada valor válido de CORDIC
            if (cordic_vector_inst.valid_out) begin
                reg [W-1:0] d;

                d = z_sal - cordic_vector_inst.z_anterior;
                acc <= (((d<<F) - acc)*ALFA + 2^15) >>> 16;
                audio <= (acc + 2^(F-1)) >>> F;
                frec <= d[F-1:0];
            end else begin
                // Borra valores anteriores al salir de un valor válido
                acc <= 0;
                z_sal <= 0;
            end
        end
    end

endmodule
