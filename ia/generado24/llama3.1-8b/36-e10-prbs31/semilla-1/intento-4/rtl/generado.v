module prbs31(
    input clk,
    input rst,
    output reg gen_en,
    output wire inyecta,
    output [15:0] gen,
    output wire chk_val,
    output [15:0] chk,
    output [15:0] err_pal,
    output [31:0] errores
);

    reg [31:0] state;

    always @(posedge clk) begin
        if (rst) begin
            gen_en <= 1'b0;
            inyecta <= 1'b0;
            chk_val <= 1'b0;
            err_pal <= '0;
            errores <= '0;
            state <= '0;
        end else begin
            // Generador PRBS.
            if (gen_en) begin
                gen[15:0] <= state[31:16];
                chk[15:0] <= state[15:0];
                err_pal[15:0] <= state[31:16];
                if (~state[31]) begin
                    inyecta <= 1'b1;
                    errores <= errores + 32'd1;
                end else begin
                    inyecta <= 1'b0;
                end
            end

            // Actualizar el estado del generador.
            state <= {state[30:0], ~state[31]};
        end
    end

endmodule
