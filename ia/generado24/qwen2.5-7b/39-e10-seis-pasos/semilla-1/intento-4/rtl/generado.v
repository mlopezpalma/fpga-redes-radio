module seis_pasos (input clk, rst, hall[2:0], sentido, pwm,
                   output reg [5:0] puertas, output reg error);
    localparam SECTORS = 6;
    localparam DEGREES_PER_SECTOR = 60;

    typedef enum {A, B, C} Phase;
    Phase phase[2*SECTORS-1:0];
    integer sector_center[0:SECTORS-1];

    // Initialize sectors and phases
    initial begin
        for (integer i = 0; i < SECTORS; i++) begin
            sector_center[i] = 60 + DEGREES_PER_SECTOR * i;
            phase[i]         = Phase'(i % 3);
            phase[i+SECTORS] = Phase'((i + 1) % 3);
        end
    end

    // Calculate the output based on hall sensor inputs and current sector
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            puertas <= 6'b0;
            error   <= 1'b1;
        end else begin
            integer high_fem, low_fem;
            Phase high_phase, low_phase;

            // Determine the phase with highest and lowest fem values
            for (integer i = 0; i < SECTORS; i++) begin
                if ((hall == {1, 0, 0}) && 
                    (i*DEGREES_PER_SECTOR + 30 >= 0) && 
                    (i*DEGREES_PER_SECTOR + 210 <= DEGREES_PER_SECTOR * SECTORS)) begin
                    high_fem = max(fem(i*DEGREES_PER_SECTOR + 30), 
                                   fem(i*DEGREES_PER_SECTOR + 90), 
                                   fem(i*DEGREES_PER_SECTOR + 150));
                    low_fem  = min(fem(i*DEGREES_PER_SECTOR + 30), 
                                   fem(i*DEGREES_PER_SECTOR + 90), 
                                   fem(i*DEGREES_PER_SECTOR + 150));

                    high_phase = phase[i*DEGREES_PER_SECTOR + max_index];
                    low_phase  = phase[i*DEGREES_PER_SECTOR + min_index];

                    if (high_fem == pwm && low_fem == 0) begin
                        puertas <= {phase_to_bits(high_phase), phase_to_bits(low_phase)};
                        error   <= 1'b0;
                    end else begin
                        puertas <= 6'b1;
                        error   <= 1'b1;
                    end
                end
            end
        end
    end

    function integer max(real a, real b, real c);
        return (a >= b) ? ((a >= c) ? a : c) : ((b >= c) ? b : c);
    endfunction

    function integer min(real a, real b, real c);
        return (a <= b) ? ((a <= c) ? a : c) : ((b <= c) ? b : c);
    endfunction

    function integer max_index(real a, real b, real c);
        if (a == max(a, b, c)) return 0;
        else if (b == max(a, b, c)) return 1;
        else return 2;
    endfunction

    function integer min_index(real a, real b, real c);
        if (a == min(a, b, c)) return 0;
        else if (b == min(a, b, c)) return 1;
        else return 2;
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
