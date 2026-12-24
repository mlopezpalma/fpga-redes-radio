module acelerador_wb (
    input  wire clk,
    input  wire rst,

    output reg wb_ack_o,
    output reg [31:0] wb_dat_o,

    // Wishbone B4 clásico de 32 bits
    input  wire wb_cyc_i,
    input  wire wb_stb_i,
    input  wire wb_we_i,
    input  wire [3:0] wb_adr_i,
    input  wire [31:0] wb_dat_i
);

reg [31:0] a, b;
reg [31:0] acc, n;
reg [4:0] despl;

initial begin
    // Inicializar registros con ceros
    a = 32'd0;
    b = 32'd0;
    acc = 32'd0;
    n = 32'd0;
    despl = 5'd0;
end

always @(posedge clk) begin
    if (rst) begin
        // Reset del acelerador
        a <= 32'd0;
        b <= 32'd0;
        acc <= 32'd0;
        n <= 32'd0;
        despl <= 5'd0;
    end else begin
        // Procesar escrituras de A y B
        if (wb_cyc_i && wb_stb_i) begin
            case (wb_adr_i)
                3'b000: begin
                    // Escribir en a
                    a <= wb_dat_i;
                end
                3'b001: begin
                    // Escribir en b
                    b <= wb_dat_i;
                    acc <= (acc + (a * b)) & MASCARA;
                    n <= (n + 1) & MASCARA;
                end
            endcase
        end

        // Procesar lecturas de los registros
        if (wb_cyc_i && wb_stb_i) begin
            case (wb_adr_i)
                3'b000: begin
                    // Leer ID
                    wb_dat_o <= 32'd0;
                end
                3'b001: begin
                    // Leer ACC
                    wb_dat_o <= acc;
                end
                default: begin
                    // Leer RES (ReLU con recuantización a int8)
                    wb_dat_o <= (acc >> despl);
                end
            endcase
        end
    end
end

reg [3:0] wb_sel_i;

endmodule
