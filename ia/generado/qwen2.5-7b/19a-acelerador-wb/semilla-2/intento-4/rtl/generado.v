module acelerador_wb (
    input clk,
    input rst,
    input [31:0] wb_dat_i,
    output reg [31:0] wb_dat_o,
    input wb_cyc_i,
    input wb_stb_i,
    output reg wb_ack_o,
    input wb_we_i,
    input [2:0] wb_adr_i
);
    localparam ID = 32'h19A0_0100;
    reg [31:0] a, b, acc, despl, n;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            wb_dat_o <= 32'b0;
            a <= 32'b0;
            b <= 32'b0;
            acc <= 32'b0;
            despl <= 8'b0;
            n <= 8'b0;
            wb_ack_o <= 1'b0;
        end else if (wb_cyc_i && wb_stb_i) begin
            case (wb_adr_i)
                3'b000: wb_dat_o <= ID;
                3'b001: begin
                    wb_ack_o <= ~wb_ack_o; // ACK registrado
                    if (wb_we_i & wb_dat_i[3]) acc <= 32'b0; // Borrar ACC y N
                    n <= 8'b0;
                end
                3'b010: a <= wb_dat_i[31:24] << 8 | wb_dat_i[7:0];
                3'b011: b <= wb_dat_i[31:24] << 8 | wb_dat_i[7:0];
                3'b100: begin
                    if (n < 8'hF) begin
                        acc <= acc + producto(a, b);
                        n <= n + 1;
                    end
                end
                3'b101: acc <= wb_dat_i;
                3'b110: despl <= wb_dat_i[4:0];
                3'b111: begin
                    if (wb_we_i) wb_ack_o <= ~wb_ack_o; // ACK registrado
                    else wb_dat_o <= relu8(acc, despl);
                end
            endcase
        end
    end

    function [31:0] producto;
        input [7:0] a, b;
        reg [31:0] prod;
        begin
            if (a[7]) prod = -prod + 256; // Signo extendido
            if (b[7]) prod = -prod + 256; // Signo extendido
            prod = a * b;
            producto = {prod[31], prod[24:0]};
        end
    endfunction

    function [31:0] relu8;
        input [31:0] acc, despl;
        reg [7:0] shifted_acc;
        begin
            if (acc > 2**31 - 1) acc = 2**31 - 1;
            else if (acc < 0) acc = 0;
            int shifted_acc_int;
            shifted_acc_int = acc >> despl;
            if (shifted_acc_int > 127) shifted_acc_int = 127;
            if (shifted_acc_int < 0) shifted_acc_int = 0;
            shifted_acc = {shifted_acc_int[7], shifted_acc_int[6:0]};
            relu8 = shifted_acc;
        end
    endfunction

endmodule
