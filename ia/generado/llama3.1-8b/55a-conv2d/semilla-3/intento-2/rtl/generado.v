module conv3x3 (
    input  wire clk,
    input  wire rst_n,
    input  wire [7:0]  din_i [ANCHO*CI-2:0],
    output reg [7:0]  dout_o [CO-1:0]
);

parameter ANCHO = 224;
parameter CI     = 3;
parameter CO     = 64;
parameter PI     = 9;
parameter PO     = 16;
parameter CAPA   = 1;

// Ventana de convolución 3x3
module ventana3x3 (
    input  wire [7:0] din_i [ANCHO*CI-2:0],
    output reg [7:0] dout_o [9:0]
);

    // Carga la ventana de píxeles en memoria
    for (genvar i = 0; i < 3; i++) begin
        for (genvar j = 0; j < 3; j++) begin
            assign din_i[i*ANCHO + j] = din_i[i*ANCHO + ANCHO/2 + j];
        end
    end

    // Cálculo de la convolución 3x3
    for (genvar k = 0; k < PI; k++) begin
        for (genvar i = 0; i < 9; i++) begin
            if (i == 4) begin
                assign dout_o[i] = din_i[k];
            end else begin
                assign dout_o[i] = din_i[k] * {8{pesos[CI*k + i]}};
            end
        end
    end

endmodule

// Instancia la ventana de convolución 3x3
ventana3x3 u_ventana3x3 (
    .din_i(din_i),
    .dout_o(dout_o)
);

// Requántización y saturación
wire [7:0] dout_req;
assign dout_req = requantizar(dout_o, m0, c[CAPA].req.hex);

// ReLU
wire [7:0] dout_relu;
assign dout_relu = relu(dout_req);

// Saturación a 8 bits
wire [7:0] dout_sat;
assign dout_sat = saturar(dout_relu);

// Acumulación y salida
reg [CO-1:0][7:0] acumulado;
always @(posedge clk) begin
    if (rst_n == 1'b0) begin
        acumulado <= {CO{8'd0}};
    end else begin
        for (genvar i = 0; i < CO; i++) begin
            acumulado[i] <= dout_sat[8*i +: 8] + acumulado[i];
        end
    end
end

// Salida de los canales juntos
assign val_s = {CO{1'b0}};
assign sof_s = {CO{1'b0}};

// Salidas finales
assign [7:0] dout_o[CO-1:0] = acumulado;

endmodule
