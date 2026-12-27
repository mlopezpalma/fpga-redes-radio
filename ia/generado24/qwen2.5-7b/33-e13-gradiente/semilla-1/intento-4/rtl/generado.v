module gradiente #(
    parameter ANCHO=160,
    parameter BPP=8
)(input wire clk, input wire rst,
 input wire val_e, input wire sof_e, input wire [BPP-1:0] pix_e,
 output reg val_s, output reg sof_s, output reg [BPP-1:0] pix_s,
 output reg dentro);
    localparam N_PIX_VENTANA = 9;

    // Ventana para almacenar los píxeles de la ventana 3x3
    reg [2*BPP-1:0] w[N_PIX_VENTANA];
    wire [2:BPP-1] r, c;
    assign {r,c} = (pix_e >> 3) & 3;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            val_s <= 0;
            sof_s <= 0;
            dentro <= 0;
            pix_s <= 0;
            for (integer i = 0; i < N_PIX_VENTANA; i = i + 1) begin
                w[i] <= 0;
            end
        end else if (val_e) begin
            // Cargar la ventana de 3x3
            for (integer i = 0; i < N_PIX_VENTANA; i = i + 1) begin
                integer idx = i * BPP + r + c - 2;
                w[i] <= pix_e[idx];
            end
            // Calcular dentro
            within_image: if ((r == 0 || (r == 3 && c < ANCHO-1)) && (c >= 1 && c < ANCHO-1)) begin
                dentro <= 1;
            end else begin
                dentro <= 0;
            end
        end
    end

    reg [3:0] count;
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            count <= 4'b0000;
        end else if (val_e) begin
            count <= 4'b1010; // 2 en decimal
        end else if (count > 0) begin
            count <= count - 1;
        end
    end

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            val_s <= 0;
            sof_s <= 0;
        end else if (val_e && (count == 2)) begin
            val_s <= 1;
            sof_s <= sof_e;
            pix_s <= w[3*r + c];
        end
    end

endmodule
