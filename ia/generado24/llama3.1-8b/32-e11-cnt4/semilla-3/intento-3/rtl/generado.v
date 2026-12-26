module tmds_encoder(
    input  wire clk,
    input  wire rst,
    input  wire de,
    input  [1:0] c,
    input  [7:0] d,
    output reg [9:0] q,
    output reg [3:0] cnt_sign
);

// Registro para guardar la disparidad acumulada dividida entre 2
reg signed [4:0] cnt;

always @(posedge clk)
begin
    if (rst)
        cnt <= 'b0;
    else
    begin
        // Calcula la disparidad acumulada dividida entre 2
        cnt[4] <= de ? d[7] : ~d[7];
        for (int i = 3; i >= 0; i--) begin
            cnt[i] <= (cnt[i+1] << 1) | (de ? d[i] : ~d[i]);
        end
    end
end

// Codificador TMDS con latencia de 2 ciclos
assign q[9:8] = c;
always @(posedge clk)
begin
    if (rst)
        q[7:0] <= 'b0;
    else
    begin
        // Guarda la disparidad acumulada dividida entre 2 en el registro de signo
        cnt_sign <= cnt[4:1];
        
        // Codificador TMDS con latencia de 2 ciclos
        q[7] <= (cnt[0] == 1'b1) ? d[7] : ~d[7];
        for (int i = 6; i >= 0; i--) begin
            q[i] <= (q[i+1] << 1) | ((cnt[0] == 1'b1) ? d[i] : ~d[i]);
        end
    end
end

endmodule

// Instancia del módulo tmds_encoder
module top;
    reg clk, rst;
    reg de;
    reg [1:0] c;
    reg [7:0] d;
    wire [9:0] q;
    wire [3:0] cnt_sign;

    always #10 clk <= ~clk; // Genera un reloj
    initial begin
        rst <= 1'b1;
        de <= 1'b0;
        c <= 2'b00;
        d <= 8'hFF;
        #20 rst <= 1'b0;
    end

    tmds_encoder encoder(
        .clk(clk),
        .rst(rst),
        .de(de),
        .c(c),
        .d(d),
        .q(q),
        .cnt_sign(cnt_sign)
    );

endmodule
