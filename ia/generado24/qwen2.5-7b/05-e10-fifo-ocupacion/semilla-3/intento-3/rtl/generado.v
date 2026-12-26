module fifo_ocupacion #(parameter W=8, AW=4) (
    input wire wclk,
    input wire wrst,
    input wire esc,
    input wire [W-1:0] din,
    output reg llena,

    input wire rclk,
    input wire rrst,
    input wire lee,
    output reg dout,
    output reg valido,
    output reg vacia,
    output reg [AW-1:0] ocup_l
);
    localparam M = 2 << AW;
    reg [AW+1:0] be, ge, gl1, gl2;
    reg [AW+1:0] bl, gl, ge1, ge2;

    // Memoria de almacenamiento
    reg [W-1:0] mem [M-1:0];

    always @(posedge wclk or posedge wrst) begin
        if (wrst) begin
            be <= 0;
            ge <= 0;
            gl1 <= 0;
            gl2 <= 0;
            llena <= 0;
        end else begin
            reg [AW+1:0] be_s, ge_s;
            if (esc && !llena) begin
                mem[be % M] <= din;
            end
            be_s = (be + (esc && !llena)) % M;
            ge_s = gray(be_s);
            llena <= ge_s == gl2 ^ 3 << AW;
            gl2 <= gl1;
            gl1 <= gl;
            be <= be_s;
            ge <= ge_s;
        end
    end

    always @(posedge rclk or posedge rrst) begin
        if (rrst) begin
            bl <= 0;
            gl <= 0;
            ge1 <= 0;
            ge2 <= 0;
            vacia <= 1;
            valido <= 0;
            dout <= 0;
            ocup_l <= 0;
        end else begin
            reg [AW+1:0] bl_s, gl_s;
            if (lee && !vacia) begin
                dout <= mem[bl % M];
            end
            bl_s = (bl + (lee && !vacia)) % M;
            gl_s = gray(bl_s);
            vacia <= gl_s == ge2;
            ocup_l <= de_gray(ge2) - bl_s;
            ge2 <= ge1;
            ge1 <= ge;
            bl <= bl_s;
            gl <= gl_s;
            valido <= lee && !vacia;
        end
    end

    function [AW-1:0] de_gray;
        input [AW+1:0] g;
        reg [AW-1:0] b = 0;
        while (g) begin
            b ^= g;
            g >>= 1;
        end
        return b;
    endfunction

    function [AW+1:0] gray;
        input [AW+1:0] b;
        return b ^ (b >> 1);
    endfunction

endmodule
