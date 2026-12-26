module sonometro_pico #(parameter W=16, K=12) (
    input wire clk,
    input wire rst,
    input wire signed [W-1:0] x,
    input wire x_val,
    output reg signed [W-1:0] nivel,
    output reg signed [W-1:0] pico
);

parameter T = 6;
parameter F = 8;
parameter S = 16;

reg signed [W-1:0] buffer [2**K-1:0];
integer i, j;
reg signed [W-1:0] sum_x2, max_x2;
wire signed [T*F+S-1:0] db_val;
wire signed [W-1:0] level_db, peak_db;

// Tabla de conversión a dB
reg [T*F-1:0] db_table [63:0];

initial begin
    for (i = 0; i < 64; i = i + 1) begin
        db_table[i] = {F{1'b0}, $clog2(i + 1)};
    end
end

// Conversor a dB
always @(posedge clk or posedge rst) begin
    if (rst) begin
        level_db <= 'd0;
        peak_db <= 'd0;
    end else if (x_val) begin
        buffer[2**K-1:0] <= {buffer[2**K-2:0], x};
        
        sum_x2 = 0;
        max_x2 = 0;
        
        for (j = 0; j < 2**K; j = j + 1) begin
            sum_x2 += buffer[j]*buffer[j];
            
            if (buffer[j] != 'd0 && buffer[j]*buffer[j] > max_x2) begin
                max_x2 = buffer[j]*buffer[j];
            end
        end
        
        level_db = db_table[(T*F + $clog2(sum_x2)) >> S];
        peak_db = db_table[(T*F + $clog2(max_x2)) >> S];
    end
end

// Salidas
assign nivel = (level_db << 1) - 32768;
assign pico = (peak_db << 1) - 32768;

endmodule
