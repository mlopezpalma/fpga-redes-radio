module sobel_axi #(
    parameter ANCHO = 640,
    parameter BPP  = 8
) (
    input wire aclk,
    input wire aresetn,
    input wire [7:0] s_axis_x_tdata,
    output reg       s_axis_x_tvalid,
    input wire s_axis_x_tready,
    output reg        m_axis_y_tvalid,
    input wire m_axis_y_tready,
    input wire val_e,
    input wire sof_e,
    input wire [7:0] pix_e,
    output reg val_s,
    output reg sof_s,
    output reg [7:0] pix_s
);
    // Importación del módulo ventana3x3.v
    import "DPI-C" function void sobel_window_3x3(input [2:0] x, input [2:0] y, input [7:0] pixel_in, output reg [15:0] grad_x_out, output reg [15:0] grad_y_out);

    // Variables internas
    reg [8*ANCHO-1:0] buffer;
    reg [31:0] count;

    always @(posedge aclk or negedge aresetn) begin
        if (!aresetn) begin
            s_axis_x_tvalid <= 0;
            m_axis_y_tvalid <= 0;
            val_s <= 0;
            sof_s <= 0;
            pix_s <= 8'h00;
        end else begin
            // Procesamiento de la ventana 3x3
            if (val_e) begin
                count <= count + 1;
                if (count < ANCHO) begin
                    buffer[7*count+:8] <= pix_e;
                end else begin
                    for (integer i = 0; i < ANCHO - 1; i = i + 1) begin
                        buffer[7*i+7:7*i] <= buffer[7*(i+1)+6:7*(i+1)];
                    end
                    buffer[559*8+:8] <= pix_e;
                end

                if (count == ANCHO - 1) begin
                    count <= 0;
                    val_s <= 1;
                    sof_s <= 1;

                    reg [15:0] grad_x, grad_y;
                    sobel_window_3x3(1'b0, 1'b0, buffer[7*ANCHO-1:7*ANCHO-8], grad_x_out, grad_y_out);
                    pix_s <= {grad_x[7:0], grad_y[7:0]};
                end else if (count == ANCHO) begin
                    count <= 0;
                    val_s <= 0;
                    sof_s <= 0;
                end
            end

            // Validación del flujo de salida
            m_axis_y_tvalid <= val_s;
            if (m_axis_y_tready && val_s) begin
                val_s <= 0;
                sof_s <= 0;
            end
        end
    end
endmodule
