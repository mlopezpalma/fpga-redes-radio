module ultrasonidos #(parameter T_DISP=270, PERIODO=1620000, TMAX=675000, M=6659, S=20)
(
    input clk,
    input rst,
    output eco,
    input disparo_in,
    output reg val_sal = 1'b0,
    output reg [15:0] dist_mm = 16'h0000
);

reg [S-1:0] cuenta = 0;
reg [S-1:0] echo_paso = 0;
reg [S-1:0] echo_2paso = 0;

always @(posedge clk)
begin
    if (rst == 1'b1)
        begin
            disparo_in <= 1'b0;
            val_sal <= 1'b0;
            dist_mm <= 16'h0000;
            cuenta <= 0;
            echo_paso <= 0;
            echo_2paso <= 0;
        end
    else
        begin
            if (disparo_in == 1'b1)
                begin
                    disparo_in <= 1'b0;
                    cuenta <= 0;
                    echo_paso <= 0;
                    echo_2paso <= 0;
                end

            if (cuenta >= T_DISP && cuenta < PERIODO)
                disparo_in <= 1'b1;

            if (echo_2paso == M-1)
                begin
                    dist_mm <= {cuenta[M-1] << S, cuenta[M-2:0]};
                    val_sal <= 1'b1;
                end

            if (echo_paso == TMAX-1)
                echo_2paso <= echo_2paso + 1;

            if (echo_paso >= M)
                begin
                    dist_mm <= 16'hFFFF;
                    val_sal <= 1'b1;
                end

            if (disparo_in == 1'b0 && cuenta < PERIODO)
                begin
                    if (echo_2paso > TMAX-1)
                        echo_paso <= 0;
                    else
                        echo_paso <= echo_paso + 1;

                    if (echo_paso >= M)
                        echo_2paso <= echo_2paso + 1;
                end

            cuenta <= cuenta + 1;
        end
end

assign eco = echo_paso == M-1 ? 1'b1 : 0;

endmodule
