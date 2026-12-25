module mac_seg #(parameter NLOG = 10, parameter G = 7, parameter WA = 16 + NLOG)
                (
                 input         clk,
                 input         rst,
                 input  [7:0]   val,
                 input  [1:0]   primero,
                 input  [1:0]   ultimo,
                 input  [7:0]   a,
                 input  [7:0]   w1,
                 input  [7:0]   w2,
                 input  [4:0]   desp,
                 output        relu,
                 output reg    y1,
                 output reg    y2,
                 output reg [WA-1:0] acc1,
                 output reg [WA-1:0] acc2,
                 output reg [7:0] val_sal
                );

reg [7:0] producto;
reg [17:0] suma_parcial;

always @(posedge clk or posedge rst)
begin
    if (rst)
        begin
            producto <= 8'b00000000;
            suma_parcial <= 18'd0;
            acc1 <= WA'(0);
            acc2 <= WA'(0);
            val_sal <= 8'b00000000;
        end
    else
        begin
            if (primero == 2'b01)
                producto <= a * empaquetado(w1, w2);
            else if (ultimo == 2'b10)
                producto <= producto + a * empaquetado(w1, w2);

            if (producto[17:0] >= (1 << desp))
                suma_parcial <= producto[35:18] + producto[17];
            else
                suma_parcial <= producto;

            if ((suma_parcial[17:0] >= (1 << desp)) && (suma_parcial[35:18] < 2**14))
                begin
                    acc1 <= acc1 + suma_parcial[35:18];
                    acc2 <= acc2 + suma_parcial[17:0];
                end

            if ((primero == 2'b11) || (ultimo == 2'b10))
                begin
                    y1 <= requant(acc1, desp, relu);
                    y2 <= requant(acc2, desp, relu);
                    val_sal <= {y1[7:0], y2[7:0]};
                end
        end
end

always @*
begin
    relu = (val == 8'b10000000);
end

function empaquetado;
input [7:0] w1, w2;
begin
    empaquetado = {w1 << 18, w2};
end

function requant;
input [WA-1:0] acc,
             [4:0] d,
             relu;
begin
    if (d == 5'd0)
        begin
            requant = acc >> d;
        end
    else
        begin
            requant = (acc + ((1 << (d - 1)) ? 1 : 0)) >> d;
        end

    if (!relu)
        requant = min(max(requant, -128), 127);
end
endmodule
