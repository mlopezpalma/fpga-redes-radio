module cic_poda(
    input  wire clk,
    input  wire rst,
    input  signed [WIN-1:0] x,
    input  wire x_val,
    output signed [WOUT-1:0] y,
    output wire y_val
);

    // Parámetros de la poda
    parameter R = 16;
    parameter N = 4;
    parameter M = 1;
    parameter WIN = 16;
    parameter WOUT = 16;

    // Registros de integradores
    reg signed [R-1:0] b[N-1:0];

    // Registros de peines
    reg signed [R-1:0] a[N-1:0];

    // Salida exacta
    wire signed [WOUT-1:0] y_exacto;

    // Modelo del CIC con poda de Hogenauer
    assign y_exacto = cic_exacto({{N-1{b[0]}}, b[N-2:0]}, R, N, M);

    // Parámetros de la poda
    localparam PODA = {1'b1, 4'b1111, 7'b1111111, 10'b1111111111, 11'b11111111111,
                       12'b111111111111, 13'b1111111111111, 14'b11111111111111, 16'b111111111111111};

    // Compara bit a bit con el modelo podado
    always @(posedge clk) begin
        if (rst) begin
            y <= 0;
            y_val <= 0;
        end else begin
            for (int i = 0; i < WOUT; i++) begin
                if (y_exacto[i] == PODA[i]) begin
                    y[WOUT-1-i] <= x[WIN-1-i];
                    y_val <= 1;
                end else begin
                    y[WOUT-1-i] <= 0;
                    y_val <= 0;
                end
            end
        end
    end

    // Integradores segmentados
    always @(posedge clk) begin
        if (rst) begin
            b <= {{N-1{R'd0}}, {R{R'd0}}};
        end else begin
            for (int i = 0; i < N; i++) begin
                a[i] <= x[WIN-1-i];
                b[i] <= a[i] + b[i];
            end
        end
    end

    // Peines segmentados
    always @(posedge clk) begin
        if (rst) begin
            a <= {{N-1{R'd0}}, {R{R'd0}}};
        end else begin
            for (int i = 0; i < N; i++) begin
                a[i] <= b[i];
            end
        end
    end

endmodule

// Función de la salida exacta del CIC
function signed [WOUT-1:0] cic_exacto(input signed [R-1:0] x, input R, N, M);
    reg signed [WOUT-1:0] y;
    integer i;

    for (i = 0; i < WOUT; i++) begin
        y[WOUT-1-i] <= 0;
    end

    for (i = 0; i < N; i++) begin
        if (x[R-1-i] != 0) begin
            y[WOUT-1-i] <= x[R-1-i];
        end
    end

    return y;
endfunction
