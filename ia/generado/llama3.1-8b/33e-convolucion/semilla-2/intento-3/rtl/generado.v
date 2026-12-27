module convolucion #(
    parameter ANCHO = 160,
    parameter BPP   = 8
) (
    input  clk,
    input  rst,
    input  val_e,
    input  sof_e,
    input  [BPP-1:0] pix_e,
    output logic val_s,
    output logic sof_s,
    output logic dentro,
    output [9*BPP-1:0] ventana,
    output logic signed [7:0] k0, k1, k2, k3, k4, k5, k6, k7, k8,  // pesos con signo
    output logic signed [3:0] desp,      // desplazamiento de la suma
    output [BPP-1:0] sesgo,              // valor de saturación (sin signo)
    output [BPP-1:0] pix_s               // salida convolucionada
);

logic signed [7:0] w[9];
logic dentro_;

// ventana 3x3
ventana3x3 #(
    .ANCHO(ANCHO),
    .BPP(BPP)
) ventana3x3_i (
    .clk(clk),
    .rst(rst),
    .val_e(val_e),
    .sof_e(sof_e),
    .pix_e(pix_e),
    .salida(dentro_, ventana)
);

// inicialización
always_comb begin
    for (int i = 0; i < 9; i++) begin
        w[i] = ventana[i*BPP +: BPP];
    end
end

// convolución
always @(posedge clk) begin
    if (val_e && !dentro_) begin
        dentro <= 1'b0;
        pix_s <= 'b0;
    end else if (val_e && dentro_) begin
        logic signed [7:0] suma = {k0*w[0], k1*w[1], k2*w[2], k3*w[3], 
                                   k4*w[4], k5*w[5], k6*w[6], k7*w[7], k8*w[8]};
        logic signed [15:0] sat = suma + (1 << (desp-1));
        pix_s <= {{(sat[15:BPP+desp] >> desp) + sesgo, {BPP{1'b0}}}};
    end
end

// sincronización de sof_s y dentro
always @(posedge clk) begin
    if (val_e && !dentro_) begin
        sof_s <= 1'b0;
    end else if (val_e && dentro_) begin
        sof_s <= val_s;
    end
end

initial begin
    // inicialización de pesos con signo
    k0 = 8'd57;
    k1 = 8'd2;
    k2 = 8'd-1;
    k3 = 8'd-1;
    k4 = 8'd4;
    k5 = 8'd2;
    k6 = 8'd1;
    k7 = 8'd-1;
    k8 = 8'd0;

    // inicialización de desplazamiento y sesgo
    desp = 4'd4;
    for (int i = 0; i < BPP; i++) begin
        sesgo[i] = 1'b0;
    end

end

endmodule
