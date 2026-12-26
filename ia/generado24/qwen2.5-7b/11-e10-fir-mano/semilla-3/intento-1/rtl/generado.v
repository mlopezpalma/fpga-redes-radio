module fir_hls (
    input wire clk,
    input wire rst,
    input wire [15:0] x_dato,
    input wire x_valido,
    output reg x_listo,
    output wire [15:0] y_dato,
    output reg y_valido,
    input wire y_listo
);

parameter N = 16;
parameter FRAC = 15;

localparam COEF_WIDTH = 16;
localparam ACCUM_WIDTH = 32;
localparam SATURATE_WIDTH = 16;

reg [N-1:0] x_reg;
wire [COEF_WIDTH-1:0] coef [N-1:0];
integer k;

// Coeficientes en Q1.15
initial begin
    for (k = 0; k < N; k = k + 1) begin
        case (k)
            0: coef[k] = -16'd2938;
            1: coef[k] = -16'd4724;
            2: coef[k] = -16'd5948;
            3: coef[k] = -16'd6739;
            4: coef[k] = -16'd7061;
            5: coef[k] = -16'd6908;
            6: coef[k] = -16'd6298;
            7: coef[k] = -16'd5317;
            8: coef[k] = -16'd4081;
            9: coef[k] = -16'd2659;
           10: coef[k] = -16'd1102;
           11: coef[k] =    16'd378;
           12: coef[k] =   -16'd480;
           13: coef[k] =  -16'd1959;
           14: coef[k] =  -16'd5037;
           15: coef[k] = -16'd8247;
            default: coef[k] = 16'd0;
        endcase
    end
end

reg [ACCUM_WIDTH-1:0] acc;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        x_reg <= {N{16'b0}};
        y_valido <= 1'b0;
        y_dato <= 16'd0;
        x_listo <= 1'b0;
    end else begin
        if (!y_listo && !x_listo) begin
            x_reg <= {x_reg[N-2:0], x_dato};
            acc <= 'd0;
            for (k = 0; k < N; k = k + 1) begin
                acc <= acc + $signed(coef[k]) * $signed(x_reg[k]);
            end
            y_valido <= 1'b0;
            if (y_listo || x_listo) begin
                y_dato <= {acc[ACCUM_WIDTH-1:FRAC+1], FRAC{1'b1}} >> (FRAC + 1);
                if (y_dato > 'h7FFF || y_dato < '-8000) begin
                    y_dato <= (y_dato > 'h7FFF) ? 'h7FFF : '-8000;
                end
                x_listo <= 1'b1;
            end else begin
                y_valido <= 1'b1;
                x_listo <= 1'b0;
            end
        end else if (x_listo && !y_listo) begin
            y_dato <= {acc[ACCUM_WIDTH-1:FRAC+1], FRAC{1'b1}} >> (FRAC + 1);
            if (y_dato > 'h7FFF || y_dato < '-8000) begin
                y_dato <= (y_dato > 'h7FFF) ? 'h7FFF : '-8000;
            end
            x_listo <= 1'b0;
        end else if (!x_listo && !y_listo) begin
            x_reg <= {x_reg[N-2:0], x_dato};
        end
    end
end

assign y_listo = (y_valido & rst) | ~avanza;

endmodule
