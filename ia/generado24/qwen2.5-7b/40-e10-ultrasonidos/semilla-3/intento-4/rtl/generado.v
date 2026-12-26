module ultrasonidos #(
    parameter T_DISP=10,
    parameter PERIODO=60,
    parameter TMAX=25,
    parameter M=349873,
    parameter S=20
) (
    input wire clk, rst,
    output reg [15:0] dist_mm,
    output reg disparo, val_sal,
    input wire eco
);
    localparam F_CLK = 27_000_000;
    
    reg [31:0] ciclo_cnt;
    reg [31:0] echo_cnt; // Aseguramos que esta variable esté correctamente definida
    reg [31:0] medida_cnt;
    reg echo_synced;

    parameter FUERA = 65535;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ciclo_cnt <= 0;
            echo_cnt <= 0; // Inicializamos eco_cnt aquí
            medida_cnt <= 0;
            echo_synced <= 0;
            disparo <= 0;
            val_sal <= 0;
            dist_mm <= 0;
        end else begin
            if (medida_cnt < PERIDO) begin
                ciclo_cnt <= ciclo_cnt + 1;
            end else if (ciclo_cnt >= T_DISP && echo_synced) begin
                medida_cnt <= 0;
                eco_cnt <= 0; // Reiniciamos eco_cnt aquí
                echo_synced <= 0;
                disparo <= 0;
                val_sal <= 1;
            end else if (echo_synced) begin
                eco_cnt <= eco_cnt + 1;
                medida_cnt <= medida_cnt + 1;
            end else if (ciclo_cnt == T_DISP) begin
                echo_synced <= 1;
                disparo <= 1;
            end else if ((ciclo_cnt - T_DISP) >= TMAX || echo_synced) begin
                val_sal <= 0;
                dist_mm <= FUERA;
            end
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            eco_cnt <= 0; // Inicializamos eco_cnt aquí
        end else if (echo_synced && eco < TMAX * F_CLK / 1_000_000) begin
            echo_cnt <= echo_cnt + 1;
        end else if ((ciclo_cnt - T_DISP) >= TMAX || echo_synced) begin
            dist_mm <= echo_cnt * M >> S; // Aseguramos que use eco_cnt correctamente
        end
    end

endmodule
