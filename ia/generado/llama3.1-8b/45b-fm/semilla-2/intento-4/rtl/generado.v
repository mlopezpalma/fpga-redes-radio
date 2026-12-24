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

    reg [W-1:0] z_anterior;
    reg [W-1:0] z_sal;
    reg [F-1:0] acc;

    wire [W-1:0] x_ent;
    wire [W-1:0] y_ent;
    wire [W-1:0] z_ent;
    wire valid_out_ent;

    cordic_vector #(
        .W(W),
        .M(16),
        .N(4)
    ) cordic_vector_inst (
        .clk(clk),
        .rst(rst),
        .x(x_sal),
        .y(),
        .z(z_ent),
        .val_ent(valid_in),
        .valid_out(valid_out_ent)
    );

    always @(posedge clk) begin
        if (rst) begin
            z_anterior <= 0;
            acc <= 0;
            valid_out <= 1'b0;
        end else begin
            // Procesa cada valor válido de CORDIC
            if (valid_in) begin
                reg [W-1:0] d;

                d = z_sal - z_anterior;
                acc <= (((d<<F) - acc)*ALFA + 2^15) >>> 16;
                audio <= (acc + 2^(F-1)) >>> F;
                frec <= d[F-1:0];
            end else begin
                // Borra valores anteriores al salir de un valor válido
                z_anterior <= z_sal;
            end

            if (valid_out_ent) begin
                valid_out <= 1'b1;
            end else begin
                valid_out <= 1'b0;
            end
        end
    end

endmodule
