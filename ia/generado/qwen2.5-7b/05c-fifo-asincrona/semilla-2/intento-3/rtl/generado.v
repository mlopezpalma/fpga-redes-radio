module fifo_asincrona #(parameter W=8, parameter AW=4) (
    input wire wclk,
    input wire wrst,
    input wire [W-1:0] din,
    output reg llena,
    input wire esc,

    input wire rclk,
    input wire rrst,
    output reg dout,
    output reg valido,
    output reg vacia,
    input wire lee
);

// Punteros en binario y Gray
reg [AW-1:0] be, ge;
reg [AW+1:0] gl1, gl2;
reg [AW+1:0] bl, gl;

// Puntero Gray de escritura
always @(posedge wclk or negedge wrst) begin
    if (~wrst)
        be <= 0;
    else
        be <= (esc && ~llena) ? be + 1 : be;
end

// Puntero Gray de lectura
always @(posedge rclk or negedge rrst) begin
    if (~rrst)
        bl <= 0;
    else
        bl <= lee && ~vacia ? bl + 1 : bl;
end

// Registros de punteros Gray
reg [AW:0] ge1, ge2;

always @(posedge wclk or negedge wrst) begin
    if (~wrst)
        gl1 <= 0;
    else
        gl1 <= {gl2[AW], gl2[AW-1:0]};
end

always @(posedge rclk or negedge rrst) begin
    if (~rrst)
        gl <= 0;
    else
        gl <= {gl1[AW], gl1[AW-1:0]};
end

// Calcular llena y vacia
assign ge2 = {ge1[AW], ge1[AW-1:0]};
assign llena = (gl2 ^ ~gl2[AW-1:0]) == 3;
assign vacia = (gl ^ ~gl[AW-1:0]) == 3;

// Calcular dout
always @(posedge rclk or negedge rrst) begin
    if (~rrst)
        valido <= 0;
    else
        valido <= lee && ~vacia;
end

assign dout = valido ? mem[bl] : 4'b0;

// Memoria FIFO
parameter D = (1 << AW);
reg [W-1:0] mem [0:D-1];

always @(posedge wclk or negedge wrst) begin
    if (~wrst)
        for (genvar i = 0; i < D; i = i + 1)
            mem[i] <= 4'b0;
end

// Escritura en memoria FIFO
always @(posedge wclk or negedge wrst) begin
    if (~wrst && esc && ~llena)
        mem[be % D] <= din;
end

endmodule
