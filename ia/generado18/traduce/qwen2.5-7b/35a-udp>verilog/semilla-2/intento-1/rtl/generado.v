module udp_tx (
    input wire clk, rst,
    input wire escribe,
    input wire [5:0] dir,
    input wire [7:0] dato,
    input wire envia,
    output reg ocupado,
    output reg [7:0] txd,
    output reg tx_en
);
    localparam LONG = 64;
    localparam AW = 6;
    localparam REG_RAM = 1;
    localparam MAC_DST = 48'hFFFFFFFFFFFF;
    localparam MAC_SRC = 48'h020000000030;
    localparam IP_SRC = 32'hC0A80A1E;
    localparam IP_DST = 32'hC0A80A01;
    localparam PUERTO_SRC = 30000;
    localparam PUERTO_DST = 30001;
    localparam TTL = 64;

    reg [15:0] C_IP;
    reg [7:0] b_cab, b;
    reg activo;
    reg [10:0] pos;
    reg [15:0] ident, suma;
    reg [2:0] tipo;
    reg [1:0] k_fcs;
    reg [31:0] nc;

    always @(posedge clk) begin
        if (rst) begin
            activo <= 0;
            pos <= 0;
            ident <= 0;
            suma <= 0;
            tipo <= 7'b101;
            k_fcs <= 2'd0;
            nc <= 32'h0;
        end else if (!activo) begin
            if (envia) begin
                activo <= 1;
                pos <= 0;
                suma <= {{16{C_IP[15]}}, C_IP} + {{16{ident[15]}}, ident};
                k_fcs <= 2'd0;
                nc <= 32'h0;
            end
        end else if (pos == 7) begin
            activo <= 0;
            pos <= 0;
            ident <= ident + 1;
        end else if (pos >= 8 && pos < 49) begin
            k_fcs <= {k_fcs, (pos - 48)};
            nc <= nc + {{16{b_cab[7]}}, b_cab};
        end else if (pos == 50) begin
            activo <= 0;
            pos <= 0;
            ident <= ident + 1;
        end else if (pos >= 49 && pos < 62) begin
            k_fcs <= {k_fcs, (pos - 48)};
            nc <= nc + {{16{b_cab[7]}}, b_cab};
        end else if (pos == 63) begin
            activo <= 0;
            pos <= 0;
            ident <= ident + 1;
        end else if (pos >= 49 && pos < 58) begin
            k_fcs <= {k_fcs, (pos - 48)};
            nc <= nc + {{16{b[7]}}, b};
        end else if (pos == 58) begin
            activo <= 0;
            pos <= 0;
            ident <= ident + 1;
        end else if (pos >= 59 && pos < 63) begin
            k_fcs <= {k_fcs, (pos - 48)};
            nc <= nc + {{16{b[7]}}, b};
        end else if (pos == 63) begin
            activo <= 0;
            pos <= 0;
            ident <= ident + 1;
        end else begin
            pos <= pos + 1;
        end
    end

    always @(posedge clk, negedge rst) begin
        if (!rst || !envia) begin
            ocupado <= 0;
            txd <= 8'b0;
            tx_en <= 0;
        end else if (pos < 49) begin
            b_cab <= octeto(pos - 8, ident, suma);
            k_fcs <= {k_fcs, pos - 48};
            tipo <= 3'b101;
            txd <= b_cab;
            tx_en <= 1;
        end else if (pos < 62) begin
            k_fcs <= {k_fcs, pos - 48};
            tipo <= 3'b101;
            txd <= b;
            tx_en <= 1;
        end else if (pos == 62) begin
            ocupado <= 1;
            txd <= nc[7:0];
            tx_en <= 1;
        end else begin
            ocupado <= 0;
            txd <= 8'b0;
            tx_en <= 0;
        end
    end

    function [7:0] octeto(input integer k, input unsigned id, sm);
        reg [327:0] v;
        reg [31:0] r = 8'h00; // suma UDP = 0
        integer i;

        v = {{48{MAC_DST[47]}}, MAC_SRC, 4'h0, {6'b000000}, 2'h5,
             16'h4500, (20 + 8 + LONG), id, 16'h4000, TTL, 3'h11,
             sm, IP_SRC, IP_DST, PUERTO_SRC, PUERTO_DST, (8 + LONG), 16'h0000};

        for (i = 0; i < 42; i = i + 1) begin
            if (k == i)
                r = v[327 - 8 * i:320 - 8 * i];
        end

        return r;
    endfunction

    assign C_IP = {{16{16'h4500}}, 20 + 8 + LONG, 20 + 8 + LONG} + {IP_SRC[31:16], IP_SRC[15:0], IP_DST[31:16], IP_DST[15:0]};
endmodule

module crc_paralelo (
    input wire clk, rst,
    input wire inicio,
    input wire [7:0] dato,
    input wire dato_val,
    output reg [31:0] crc
);
    reg [8:0] state;
    reg [31:0] polynomial = 32'hEDB88320;

    always @(posedge clk, negedge rst) begin
        if (!rst) begin
            state <= 9'd0;
            crc <= 32'h0;
        end else if (inicio) begin
            state <= 9'd1;
            crc <= polynomial;
        end else if (state == 9'd1 && dato_val) begin
            case (state)
                9'd1: begin
                    crc = {crc[29:0], 8'b0};
                    state <= 9'd2;
                end
                9'd2: begin
                    crc = crc << 1 ^ (dato ^ polynomial[crc[31]]);
                    state <= 9'd3;
                end
                9'd3: begin
                    if (crc[31])
                        crc = {1'b0, crc[30:0]};
                    else
                        crc = {8'b0, crc[29:0]};
                    state <= 9'd4;
                end
                9'd4: begin
                    crc = crc << 1 ^ (crc[7] ? polynomial[crc[31:25]] : 8'h0);
                    state <= 9'd5;
                end
                9'd5: begin
                    if (crc[31])
                        crc = {1'b0, crc[30:0]};
                    else
                        crc = {8'b0, crc[29:0]};
                    state <= 9'd6;
                end
                9'd6: begin
                    crc = crc << 1 ^ (crc[7] ? polynomial[crc[31:25]] : 8'h0);
                    state <= 9'd7;
                end
                9'd7: begin
                    if (crc[31])
                        crc = {1'b0, crc[30:0]};
                    else
                        crc = {8'b0, crc[29:0]};
                    state <= 9'd8;
                end
                9'd8: begin
                    crc = crc << 1 ^ (crc[7] ? polynomial[crc[31:25]] : 8'h0);
                    state <= 9'd9;
                end
            endcase
        end else if (state == 9'd9) begin
            state <= 9'd1;
            crc <= {16'b0, 16'b0};
        end
    end
endmodule

// $readmemh "archivo.hex", mem;
