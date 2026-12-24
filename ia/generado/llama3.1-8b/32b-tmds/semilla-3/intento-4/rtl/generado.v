module tmds(
    input clk,
    input rst,
    input de,
    input [1:0] c,
    input [7:0] d,
    output reg [9:0] q,
    output reg signed [8:0] cnt
);

reg [8:0] q_m;
reg xnor;

always @(posedge clk)
begin
    if (rst == 1'b1) begin
        q <= 'b0;
        cnt <= -8'd8; // Inicializar el contador con un valor válido.
        xnor <= 0;
    end else begin
        // Etapa 1: q_m con XOR o XNOR encadenadas, XNOR si N1(d) > 4 o si N1(d) = 4 y d[0] = 0,
        q_m[8] <= (d[7] ^ d[6]) ^ xnor;
        for (int i = 7; i >= 0; i--) begin
            if ((i == 0 && d[0] == 1'b0) || (i == 4 && d[7] + d[6] > 3)) begin
                q_m[i] <= (q_m[i+1]) ^ d[i];
            end else begin
                q_m[i] <= q_m[i+1] ^ (~d[i]);
            end
        end
        xnor <= (d[7] + d[6] > 3) || (d[7] + d[6] == 3 && d[0] == 1'b0);
    end
end

always @(posedge clk)
begin
    if (rst == 1'b1) begin
        cnt <= -8'd8; // Inicializar el contador con un valor válido.
    end else begin
        // Etapa 2: inversión de q_m[7:0] según la disparidad acumulada cnt y la de q_m[7:0]
        for (int i = 0; i < 8; i++) begin
            if ((cnt > -8'd1 && q_m[i]) || (cnt < 8'd-1 && ~q_m[i])) begin
                q[i] <= (~q_m[i]);
            end else begin
                q[i] <= q_m[i];
            end
        end
    end
end

always @(posedge clk)
begin
    if (rst == 1'b1) begin
        de <= 0;
        c <= 2'h00; // Inicializar los registros con valores válidos.
        d <= 8'd0;
    end else begin
        // Actualizar cnt y q según la entrada actual
        case ({de, c[1], c[0]})
            3'b000: begin
                q <= 'b1101010100;
                cnt <= -8'd8; // Inicializar el contador con un valor válido.
            end
            3'b001: begin
                q <= 'b0010101011;
                cnt <= -8'd8; // Inicializar el contador con un valor válido.
            end
            3'b010: begin
                q <= 'b0101010100;
                cnt <= -8'd8; // Inicializar el contador con un valor válido.
            end
            3'b011: begin
                q <= 'b1010101011;
                cnt <= -8'd8; // Inicializar el contador con un valor válido.
            end
        endcase
    end
end

endmodule
