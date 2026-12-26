module sd_lvds_r64 (
    input clk,
    input rst,
    input comp,
    output reg [11:0] fb,
    output reg y_val
);
    localparam B = 2 + 2 * 6; // 14 bits
    localparam R = 64;
    localparam N = 2;
    localparam WOUT = 12;

    reg [B-1:0] internal_bits;
    reg signed [WOUT-1:0] scale;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            fb <= 4'b0000; // Initialize to zero, 12-bit value
            y_val <= 0;    // Initialize y_val to 0
            internal_bits <= 0;
            scale <= 0;
        end else begin
            // Update the internal bits based on comp signal and previous state
            if (comp) begin
                internal_bits <= {internal_bits[B-2:0], comp};
            end

            // Calculate the scale value
            scale <= R * R >> N;

            // Output fb and y_val based on the internal bits and scale
            fb <= internal_bits[11:0];
            y_val <= internal_bits[B-1];
        end
    end

    // Define the salida function as per the Python model
    always @(*) begin
        internal_bits = SD.salida(internal_bits, R, N, WOUT);
    end

    // Define the tension function as per the Python model
    always @(*) begin
        scale = SD.tension(scale, R, N, WOUT);
    end

    // Connect to 44b model
    assign SD_Bucle = (internal_bits == {B{1'b1}});
    assign SD_tension_esperada = tension_esperada(R * R / (2 ** N));

endmodule
