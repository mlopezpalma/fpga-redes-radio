module tmds_dec (
    input wire clk,
    input wire rst,
    input wire [9:0] q,
    output reg de,
    output reg [1:0] c,
    output reg [7:0] d
);

// Inicialización del banco de soluciones
reg [31:0] codified;
reg [3:0] controls;
integer i;

initial begin
    // Inicializar el banco de soluciones con los datos proporcionados
    for (i = 0; i < 256; i++) begin
        if ((i >> 1) & 1) controls[i/4] = {1, 0};
        else controls[i/4] = {0, 1};
        codified[i*4+3:i*4] = TMDS.modelo(i);
    end
end

reg [9:0] q_reg;
always @(posedge clk or posedge rst) begin
    if (rst) q_reg <= 10'b0;
    else     q_reg <= q;
end

// Registros para almacenar los valores de salida
reg de_reg, c_reg[1:0], d_reg[7:0];

always @(posedge clk or posedge rst) begin
    if (rst) begin
        de_reg <= 1'b0;
        c_reg <= 2'b00;
        d_reg <= 8'bx;
    end else begin
        de_reg <= de;
        c_reg <= c;
        d_reg <= d;
    end
end

always @(posedge clk or posedge rst) begin
    if (rst) begin
        de <= 1'b0;
        c <= 2'b00;
        d <= 8'bx;
    end else begin
        if (q_reg[9]) begin
            case(q_reg[8])
                1: d <= ~d_reg; // Invertir bits si q[8] = 1
                0: d <= d_reg;  // Mantener bits si q[8] = 0
            endcase
        end else begin
            de <= 1'b1;
            if (q_reg[3:0] == controls) begin
                case(q_reg[9])
                    1: d <= codified[q_reg[27:24]];
                    0: d <= ~codified[q_reg[27:24]]; // Invertir bits si q[9] = 1
                endcase
            end else begin
                de <= 1'b0;
                c <= {q_reg[7], q_reg[6]};
            end
        end
    end
end

endmodule
