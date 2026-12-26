module vad (
    input clk,
    input rst,
    input [7:0] val [15:0],
    output reg voz,
    output reg [11:0] s
);

parameter UMBRAL = 550;
parameter H = 4;

reg [3:0] cnt;
reg [7:0] val_sal [15:0];

wire activa;

always @(posedge clk) begin
    if (rst)
        cnt <= #1 {4{1'b0}};
    else begin
        for (int i=0; i<16; i++) begin
            activa |= (val[i][7:0] > UMBRAL);
            val_sal[i] = val[i];
        end
        voz <= activa || (cnt != 0);
        if (activa) begin
            cnt <= #1 H;
        end else begin
            cnt <= #1 cnt - 1;
        end
    end
end

always @(posedge clk)
    for (int i=0; i<16; i++) begin
        s <= {s[11:8], val_sal[i][7:0] + b[i][3:0]};
    end

// Entradas y salidas adicionales
input [3:0] b [15:0];
output reg voz_out;

assign voz_out = voz;
endmodule
