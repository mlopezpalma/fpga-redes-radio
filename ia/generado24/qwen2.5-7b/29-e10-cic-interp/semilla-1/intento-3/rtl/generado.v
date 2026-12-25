module cic_int #(
    parameter R = 8,
    parameter N = 3,
    parameter M = 1,
    parameter WIN = 16,
    parameter WOUT = 16
) (
    input wire clk, rst,
    input signed [WIN-1:0] x,
    input x_val,
    output reg signed [WOUT-1:0] y,
    output reg y_val
);

    localparam B = WIN + N * $clog2(R * M);
    localparam SH = N * $clog2(R * M) - $clog2(R);

    // Registro para almacenar los valores de entrada
    reg [B-1:0] dl [N-1:0][M-1:0];
    // Registro para almacenar la acumulación
    reg [B-1:0] ig [N-1:0];

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            // Inicialización de los registros a cero
            dl <= '{default: 0};
            ig <= '{default: 0};
            y_reg <= 0;
            y_val_reg <= 0;
        end else if (x_val) begin
            reg [B-1:0] u = x;
            for (integer k = 0; k < N; k = k + 1) begin
                dl[k][M-2:0] <= {dl[k][M-2:0], u};
                u = $signed(envolve(u - dl[k][M-1]));
            end
            reg signed [B-1:0] ent = u;
            for (integer i = 0; i < R; i = i + 1) begin
                if (i == 0) ig[0] <= $signed(envolve(ig[0] + ent));
                else ig[i] <= $signed(envolve(ig[i] + ig[i-1]));
            end
            y_reg <= $signed(envolve(ig[N-1] >> SH)[WOUT-1:0]);
            y_val_reg <= 1;
        end else begin
            y_val_reg <= 0;
        end
    end

    always @(posedge clk) begin
        y <= y_reg;
        y_val <= y_val_reg;
    end

endmodule

function signed [WOUT-1:0] evolve(signed [B-1:0] v);
    if (v >> B) begin
        return v - (1 << B);
    end else begin
        return v;
    end
endfunction
