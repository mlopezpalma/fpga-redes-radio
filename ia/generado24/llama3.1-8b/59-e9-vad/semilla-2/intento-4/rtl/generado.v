module vad (
    input clk,
    input rst,
    output reg voz_out,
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
            if (val[i][7:0] > UMBRAL) activa = 1'b1;
            else activa = 1'b0;
        end
        voz_out <= activa || (cnt != 0);
        if (activa) cnt <= #1 H;
        else cnt <= #1 cnt - 1;
    end
end

always @(posedge clk)
    for (int i=0; i<16; i++) begin
        s[11:8] <= {s[11:8], val_sal[i][7:0]};
        if (i == 15) begin
            s[3:0] <= b[i];
        end
    end

// Entradas adicionales
input [3:0] b [15:0];

initial voz_out = 1'b0;
endmodule
