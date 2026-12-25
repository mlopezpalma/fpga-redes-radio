module seis_pasos #(parameter VDC_HIGH = 1) (input clk, rst, hall[2:0], sentido, pwm,
                                            output reg [5:0] puertas, output error);
    localparam SECTORS = 6;
    localparam DEGREES_PER-sector = 60;
    localparam PWM_HIGH = VDC_HIGH;

    typedef enum {A, B, C} Phase;
    Phase phase[2*SECTORS-1:0];
    integer sector_center[0:SECTORS-1];
    real fem[3][0:2*SECTORS-1];

    initial begin
        // Initialize sectors and phases
        for (integer i = 0; i < SECTORS; i++) begin
            sector_center[i] = 60 + DEGREES_PER-sector * i;
            phase[i]         = Phase'(i % 3);
            phase[i+SECTORS] = Phase'((i + 1) % 3);
        end

        // Initialize fem values based on the center of each sector
        for (integer s = 0; s < SECTORS; s++) begin
            real max_fem, min_fem;
            integer max_index, min_index;
            for (integer d = 0; d < DEGREES_PER-sector; d++) begin
                real angle = $signed(d - sector_center[s]) * 2 * math.pi / DEGREES_PER-sector;
                fem[0][s*DEGREES_PER-sector + d] = sin(angle);
                fem[1][s*DEGREES_PER-sector + d] = cos(angle);
                fem[2][s*DEGREES_PER-sector + d] = -sin(angle - math.pi / 3);
            end
            max_fem = max(fem[0], max(fem[1], fem[2]));
            min_fem = min(fem[0], min(fem[1], fem[2]));

            for (integer i = 0; i < DEGREES_PER-sector; i++) begin
                if (fem[0][s*DEGREES_PER-sector + i] == max_fem) max_index = s*DEGREES_PER-sector + i;
                else if (fem[1][s*DEGREES_PER-sector + i] == max_fem) max_index = s*DEGREES_PER-sector + i;
                else if (fem[2][s*DEGREDES_PER-sector + i] == max_fem) max_index = s*DEGREDES_PER-sector + i;

                if (fem[0][s*DEGREDES_PER-sector + i] == min_fem) min_index = s*DEGREDES_PER-sector + i;
                else if (fem[1][s*DEGREDES_PER-sector + i] == min_fem) min_index = s*DEGREDES_PER-sector + i;
                else if (fem[2][s*DEGREDES_PER-sector + i] == min_fem) min_index = s*DEGREDES_PER-sector + i;
            end
            phase[max_index]  = Phase'(max_index % 3);
            phase[min_index]  = Phase'(min_index % 3);
        end

        // Calculate the output based on hall sensor inputs and current sector
        always @(posedge clk or posedge rst) begin
            if (rst)
                puertas <= 6'b0;
            else begin
                integer high_fem, low_fem;
                Phase high_phase, low_phase;
                for (integer i = 0; i < SECTORS; i++) begin
                    if (hall == {1, 0, 0}) begin
                        high_fem = max(fem[0][i*DEGREES_PER-sector + 30], max(fem[1][i*DEGREES_PER-sector + 90], fem[2][i*DEGREES_PER-sector + 150]));
                        low_fem  = min(fem[0][i*DEGREES_PER-sector + 30], min(fem[1][i*DEGREES_PER-sector + 90], fem[2][i*DEGREES_PER-sector + 150]));
                        high_phase = phase[i*DEGREES_PER-sector + max_index];
                        low_phase  = phase[i*DEGREES_PER-sector + min_index];
                    end
                end

                if (high_fem == PWM_HIGH && low_fem == 0)
                    puertas <= {phase_to_bits(high_phase), phase_to_bits(low_phase)};
                else
                    puertas <= 6'b1;
            end
        end
    end

    function integer max(real a, real b, real c);
        return (a >= b) ? ((a >= c) ? a : c) : ((b >= c) ? b : c);
    endfunction

    function integer min(real a, real b, real c);
        return (a <= b) ? ((a <= c) ? a : c) : ((b <= c) ? b : c);
    endfunction

    function integer phase_to_bits(Phase p);
        case(p)
            A: return 2'b01;
            B: return 2'b10;
            C: return 2'b11;
        default: return 2'b00;
        endcase
    endfunction

endmodule
