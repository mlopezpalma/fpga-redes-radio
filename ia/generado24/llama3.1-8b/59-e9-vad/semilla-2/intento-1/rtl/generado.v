module vad (
    input clk,
    input rst,
    input [7:0] val,
    input [3:0] b [15:0],
    output reg voz,
    output reg s [11:0]
);

reg [3:0] cnt;
reg [7:0] val_sal;
wire activa;

parameter UMBRAL = 550;
parameter H = 4;

always @(posedge clk) begin
    if (rst)
        cnt <= #1 {4{1'b0}};
    else begin
        activa <= |val;
        s <= #1 val_sal + b[15][7:0] * UMBRAL;
        voz <= activa || (cnt != 0);
        if (activa) begin
            cnt <= #1 H;
        end else begin
            cnt <= #1 cnt - 1;
        end
    end
end

always @(posedge clk)
    val_sal <= #1 (b[15][7:0] + s) > UMBRAL ? b[15][7:0] : val;

endmodule

module top;
    // Instancia del módulo vad
    vad vad_inst (
        .clk(clk),
        .rst(rst),
        .val(val[0]),
        .b(b),
        .voz(voz_out),
        .s(s_out)
    );

    // Resto de la implementación del sistema...
endmodule
