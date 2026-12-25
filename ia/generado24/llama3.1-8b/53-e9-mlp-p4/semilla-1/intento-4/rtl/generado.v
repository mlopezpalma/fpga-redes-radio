module mlp_p4(
    input  wire clk,
    input  wire rst,
    input  wire ent_val,
    input  wire [63:0] ent_dato,
    output reg listo,
    output reg val_sal,
    output reg [3:0] clase,
    output reg [31:0] punt
);

reg [7:0] imagen[8];
reg [31:0] w1, w2;
reg [31:0] b1, b2;

wire [63:0] x_temp, y_temp;

assign listo = ~rst & val_sal;

always @(posedge clk) begin
    if (rst) begin
        imagen <= '{8{1'b0}};
        w1 <= 32'h00000000;
        w2 <= 32'h00000000;
        b1 <= 32'h00000000;
        b2 <= 32'h00000000;
        val_sal <= 1'b0;
    end
    else if (ent_val) begin
        imagen[7:0] <= ent_dato[63:56], ent_dato[55:48], ent_dato[47:40],
                     ent_dato[39:32], ent_dato[31:24], ent_dato[23:16],
                     ent_dato[15:8], ent_dato[7:0];
        x_temp = imagen[7] * w1[31] + imagen[6] * w1[30] + imagen[5] * w1[29] +
                 imagen[4] * w1[28] + imagen[3] * w1[27] + imagen[2] * w1[26] +
                 imagen[1] * w1[25] + imagen[0] * w1[24];
        y_temp = imagen[7] * w2[31] + imagen[6] * w2[30] + imagen[5] * w2[29] +
                 imagen[4] * w2[28] + imagen[3] * w2[27] + imagen[2] * w2[26] +
                 imagen[1] * w2[25] + imagen[0] * w2[24];
        b1 = b1 + x_temp;
        b2 = b2 + y_temp;
    end
end

always @(posedge clk) begin
    if (rst) begin
        punt <= 32'h00000000;
        clase <= 4'b0000;
        val_sal <= 1'b0;
    end
    else if (~ent_val & ~listo) begin
        punt <= b2[31:0];
        clase <= {b2[3], b2[2], b2[1], b2[0]};
        val_sal <= 1'b1;
    end
end

always @(posedge clk) begin
    if (rst) w1 <= 32'h00000000;
    else w1 <= ent_dato[95:64];
end

always @(posedge clk) begin
    if (rst) w2 <= 32'h00000000;
    else w2 <= ent_dato[127:96];
end

always @(posedge clk) begin
    if (rst) b1 <= 32'h00000000;
    else b1 <= ent_dato[159:128];
end

always @(posedge clk) begin
    if (rst) b2 <= 32'h00000000;
    else b2 <= ent_dato[191:160];
end

assign punt = {punt[31], punt[30], punt[29], punt[28],
               punt[27], punt[26], punt[25], punt[24],
               punt[23], punt[22], punt[21], punt[20],
               punt[19], punt[18], punt[17], punt[16],
               punt[15], punt[14], punt[13], punt[12],
               punt[11], punt[10], punt[9],  punt[8],
               punt[7],  punt[6],  punt[5],  punt[4],
               punt[3],  punt[2],  punt[1],  punt[0]};

endmodule
