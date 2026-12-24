// 49-e10: corrige dos fallos de la ruta IQ detrás de 49a.
//   cambia = 1: intercambia I y Q (el espectro vuelve a su sitio)
//   retrasa = 1: retrasa I una muestra válida, para alinearla con una Q que
//                llega una muestra tarde (la imagen de la ecuación del desfase)
module corrige_iq (
    input  wire               clk,
    input  wire               rst,
    input  wire               cambia,
    input  wire               retrasa,
    input  wire signed [11:0] i, q,
    input  wire               val,
    output reg  signed [11:0] i_o, q_o,
    output reg                val_o
);
    reg signed [11:0] i_ant;                 // I de la muestra válida anterior
    wire signed [11:0] ia = retrasa ? i_ant : i;
    always @(posedge clk) begin
        val_o <= rst ? 1'b0 : val;
        if (rst) i_ant <= 12'sd0;
        else if (val) begin
            i_ant <= i;
            i_o   <= cambia ? q : ia;
            q_o   <= cambia ? ia : q;
        end
    end
endmodule
