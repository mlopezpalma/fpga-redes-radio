module pid #(
    parameter W=16,
    parameter C=18,
    parameter F=12,
    parameter FD=2,
    parameter UMAX=1000,
    parameter WA=48
) (
    input wire clk,
    input wire rst,
    input wire en,
    input wire [W-1:0] cons,
    input wire [W-1:0] med_ant,
    output reg u,
    output reg sat,
    output reg val, // Añadimos la señal val
    input wire [C-1:0] kp,
    input wire [C-1:0] ki,
    input wire [C-1:0] kd
);
    localparam WP = W + 1 + C;
    localparam L = UMAX << F;

    reg [W-1:0] med, acc, dfil, med_ant_reg, e, de, pt, inc, s, dprod, v, vr;
    wire [C-1:0] aw = (sat == 1) ? 0 : 1;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            med <= 0;
            acc <= 0;
            dfil <= 0;
            sat <= 0;
            u <= 0;
            val <= 0; // Inicializar val a 0 al reset
        end else if (en) begin
            e <= cons - med;
            de <= med_ant_reg - med;
            med_ant_reg <= med;

            pt <= {kp, {C{1'b0}}} * e;
            inc <= {ki, {C{1'b0}}} * e;
            dprod <= {kd, {C{1'b0}}} * de >> FD;

            s = acc + inc;
            if (aw == 1) begin
                if (s > L) begin
                    s <= L;
                end else if (s < -L) begin
                    s <= -L;
                end
            end

            dfil <= {dfil, dprod} >> FD;

            v = pt + s + dfil + 2**(F-1);
            vr = v >> F;

            sat <= (vr > UMAX || vr < -UMAX) ? 1 : 0;
            u <= (vr > UMAX) ? UMAX :
                 (vr < -UMAX) ? -UMAX : vr;
            val <= 1; // Establecer val a 1 después del flanco ascendente de en
        end else begin
            val <= 0; // Mantener val a 0 entre ciclos
        end
    end

endmodule
