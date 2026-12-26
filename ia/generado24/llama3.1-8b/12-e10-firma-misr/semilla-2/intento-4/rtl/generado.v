module carga_misr (
    input clk,
    input rst,
    output reg signed [15:0] firma,
    output reg fin,
    output wire [15:0] x
);

parameter K = 4;
parameter W = 16;
parameter POLY = 16'hB400;
parameter CICLOS = 300;

reg [W-1:0] m, l [K-1:0];
reg [W-1:0] a [K-1:0], x_reg [K-1:0];
reg [31:0] cuenta;

always @(posedge clk) begin
    if (rst) begin
        // Reset MISR
        m <= 0;
        for (int i = 0; i < K; i++) begin
            l[i] <= 0;
            a[i] <= 0;
            x_reg[i] <= 0;
        end
        cuenta <= 0;
    end else if (cuenta != CICLOS) begin
        // Paso MISR
        m <= {m[W-2:0], POLY} ^ x[15];
        for (int i = 0; i < K; i++) begin
            l[i] <= {l[i][W-3:0], l[(i+1)%K]};
            a[i] <= (a[i] + (l[i] ^ l[(i+1)%K])) & ((1 << W) - 1);
        end
        cuenta <= cuenta + 1;
    end else begin
        // Fin de ciclo
        fin <= 1;
    end

    // Desplazamiento Galois
    firma <= paso_lfsr(m);

end

function [W-1:0] paso_lfsr (input [W-1:0] m);
begin
    case (m[W])
        POLY: begin
            paso_lfsr = {m[W-2:0], 0};
        end
        default: begin
            paso_lfsr = m >> 1;
        end
    endcase
end

assign x = a[0];

always @(posedge clk) begin
    if (cuenta == CICLOS) begin
        x <= a[0];
    end
end

endmodule
