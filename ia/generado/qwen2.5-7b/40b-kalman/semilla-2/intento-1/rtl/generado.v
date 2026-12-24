module kalman #(
    parameter FP = 16,
    parameter KB = 24,
    parameter SK = 4
)(
    input wire clk,
    input wire rst,
    input wire val_ent,
    input wire [31:0] w,
    input wire [31:0] z,
    output reg [31:0] theta,
    output reg [31:0] sesgo,
    output reg anom,
    output reg [23:0] k0
);
    localparam FS = 16;
    localparam WP = 48;
    localparam WY = 25;
    localparam GAMMA = 16;
    localparam NREJ = 10;

    typedef struct packed {
        logic [31:0] p00, p01, p11;
        int nrech;
        logic [31:0] th, b;
        logic k0, k1;
    } state_t;

    state_t current_state, next_state;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            theta <= 0;
            sesgo <= 0;
            anom <= 0;
            k0 <= 0;
            current_state <= '0;
        end else if (val_ent) begin
            current_state <= next_state;
        end
    end

    always_comb begin
        next_state = current_state;
        next_state.th = current_state.th + w - current_state.b;
        next_state.p00 = current_state.p00 - 2 * current_state.p01 + current_state.p11 + Q00;
        next_state.p01 = current_state.p01 - current_state.p11;
        next_state.p11 = current_state.p11 + Q11;
        logic [WY-1:0] y, s;
        y = z << FS - next_state.th - w + next_state.b;
        s = next_state.p00 + R;
        if (y * y > GAMMA * s) begin
            anom <= 1;
        end else if (!anom && current_state.nrech < NREJ) begin
            next_state.k0 = next_state.p00 / s;
            next_state.k1 = next_state.p01 / s;
            next_state.th = next_state.th + red(next_state.k0 * y, KB);
            next_state.b = next_state.b + red(next_state.k1 * y, KB + SK);
            next_state.p00 = next_state.p00 - red(next_state.k0 * current_state.p00, KB);
            next_state.p01 = next_state.p01 - red(next_state.k0 * current_state.p01, KB);
            next_state.p11 = next_state.p11 - red(next_state.k1 * current_state.p01, KB + SK);
        end else begin
            anom <= 0;
        end
        next_state.nrech = (anom && !current_state.k0) ? current_state.nrech + 1 : 0;
    end

    function automatic logic [KB-1:0] red(logic [KB+KB-1:0] v, int s);
        return {v[KB-2:0], 1'b1} >> s;
    endfunction

    function automatic logic [KB+SK-1:0] div(logic [KB+KB+SK-1:0] n, logic [KB+KB-1:0] d);
        logic [KB+KB+SK-1:0] q = 0;
        for (int i = 0; i < KB + SK; i = i + 1) begin
            if (n >= d) begin
                n = n - d;
                q = q | 1 << i;
            end
        end
        return q[KB+SK-1:KB];
    endfunction

    function automatic logic [31:0] ajusta(logic [WP-1:0] v, int bits);
        if (v >> (bits - 1) == 1) begin
            return v - (1 << bits);
        end else begin
            return v & ((1 << bits) - 1);
        end
    endfunction

endmodule
