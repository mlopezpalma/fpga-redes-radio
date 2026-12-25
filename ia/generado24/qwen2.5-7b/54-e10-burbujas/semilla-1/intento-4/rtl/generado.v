module motor_burbujas
#(
    parameter P   = 54,
    parameter NZ  = 16,
    parameter AF  = 8,
    parameter T   = 32,
    parameter L   = 1024
)
(
    input  wire        rst,
    input  wire [P-1:0] entrada,
    output reg [NZ-1:0] salida,
    output reg          val_sal,
    output reg [L_LIM+7:0] burbujas
);
    localparam L_LIM = (1 << AF) - T - 2;

    wire [P-1:0] red_out;
    reg [NZ-1:0] nz_out_reg;
    reg          val_nz;
    reg [L_LIM+7:0] burbujas_reg;

    // Modelo de la red 54a
    always @(posedge rst or posedge entrada)
    begin
        if (rst) begin
            nz_out_reg <= 0;
            val_nz <= 1'b0;
            burbujas_reg <= 0;
        end else begin
            nz_out_reg <= '0;
            val_nz <= 1'b0;

            // Simulación del comportamiento de la red
            case (nz_out_reg)
                16'dFFFF: begin
                    nz_out_reg = 16'd0;
                    val_nz = 1'b1;
                end
                default: begin
                    nz_out_reg = nz_out_reg + 16'd1;
                    if (nz_out_reg == L_LIM) begin
                        nz_out_reg = '0;
                        burbujas_reg <= burbujas_reg + 8'd1;
                    end
                end
            endcase

            salida <= nz_out_reg;
            val_sal <= val_nz;
        end
    end

endmodule
