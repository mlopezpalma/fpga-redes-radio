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
    wire [NZ-1:0] nz_out;
    wire val_nz;

    // Modelo de la red 54a
    always @(posedge rst or posedge entrada)
    begin
        if (rst) begin
            salida <= 0;
            val_sal <= 0;
            burbujas <= 0;
        end else begin
            nz_out <= '0;
            val_nz <= 1'b0;

            // Simulación del comportamiento de la red
            case ({nz_out, entrada})
                {16'hFFFF, 54'd1}: nz_out = 16'd0; val_nz = 1'b1;
                default: begin
                    nz_out = nz_out + 16'd1;
                    if (nz_out == L_LIM) begin
                        nz_out = '0;
                        burbujas <= burbujas + 8'd1;
                    end
                end
            endcase

            salida <= nz_out;
            val_sal <= val_nz;
        end
    end

endmodule
