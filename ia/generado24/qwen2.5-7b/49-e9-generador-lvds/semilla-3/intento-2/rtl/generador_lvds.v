// 49-e9: generador del bus LVDS del AD9361 (el inverso de 49a), para probar
// el desentramado en bucle dentro de la FPGA. En el ciclo con «toma» = 1 se
// copian i0, q0, i1, q1; la fuente debe cambiar de muestra en el ciclo siguiente.
module generador_lvds (
    input  wire               clk,
    input  wire               rst,
    input  wire               modo2r,
    input  wire signed [11:0] i0, q0, i1, q1,
    output wire               toma,
    output reg  [5:0]         d_r, d_f,
    output reg                fr_r, fr_f
);
    reg [1:0]  pos;
    reg [47:0] m;                       // muestra copiada: {i0, q0, i1, q1}
    wire [1:0] ult = modo2r ? 2'd3 : 2'd1;
    assign toma = (pos == 2'd0);
    wire [47:0] s  = toma ? {i0, q0, i1, q1} : m;
    wire [23:0] c  = pos[1] ? s[23:0] : s[47:24];   // canal 2 en las posiciones 2 y 3
    wire        fr = modo2r ? !pos[1] : !pos[0];
    always @(posedge clk)
        if (rst) begin
            pos <= 2'd0;
            {d_r, d_f, fr_r, fr_f} <= 14'd0;
        end else begin
            m   <= s;
            pos <= (pos == ult) ? 2'd0 : pos + 2'd1;
            // par alto: {I[11:6], Q[11:6]}; par bajo: {I[5:0], Q[5:0]}
            d_r <= pos[0] ? c[17:12] : c[23:18];
            d_f <= pos[0] ? c[5:0]   : c[11:6];
            {fr_r, fr_f} <= {fr, fr};
        end
endmodule
