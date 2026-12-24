module fifo_asincrona #(parameter W=8, AW=4) (
    input  wire wclk,
    input  wire wrst,
    output logic [W-1:0] din,
    output logic        llena,

    input  wire rclk,
    input  wire rrst,
    output logic lee,
    output logic [W-1:0] dout,
    output logic         valido,
    output logic         vacia
);

// Variables internas
logic [AW+1:0] be, ge, gl1, gl2;
logic [AW+1:0] bl, gl, ge1, ge2;
logic [W-1:0] mem [0:(1<<AW)-1];
logic        esc;

always_ff @(posedge wclk or posedge wrst) begin
    if (wrst)
        be <= 0;
    else if (esc && (be < (1<<AW)))
        be <= be + 1;
end

always_ff @(negedge rclk or negedge rrst) begin
    if (rrst)
        bl <= 0;
    else if (lee && (bl < (1<<AW)))
        bl <= bl + 1;
end

// Funciones de punteros Gray
function automatic logic [AW:0] gray_to_bin(logic [AW+1:0] x);
    return x ^ (x >> 1);
endfunction

function automatic logic [AW+1:0] bin_to_gray(logic [AW:0] x);
    return {1'b0, x} ^ x;
endfunction

// Actualización de punteros Gray
always_ff @(posedge wclk or posedge wrst) begin
    if (wrst)
        ge <= 0;
    else
        ge <= bin_to_gray(be + esc);
end

always_ff @(negedge rclk or negedge rrst) begin
    if (rrst)
        gl <= 0;
    else
        gl <= bin_to_gray(bl + lee);
end

// Llenado y vacío
assign llena = (ge2 == ge1) & ~(gl2 == gl1 & {3{1'b1}});

always_ff @(posedge wclk or posedge wrst) begin
    if (wrst)
        ge1 <= 0;
    else
        ge1 <= ge;
end

assign ge2 = bin_to_gray(ge1 + esc);

// Lectura y validación de datos
always_ff @(negedge rclk or negedge rrst) begin
    if (rrst)
        gl1 <= 0;
    else
        gl1 <= gl;
end

assign gl2 = bin_to_gray(gl1 + lee);

assign vacia = (gl2 == ge1);
assign valido = !vacia;

// Salida de datos
always_ff @(posedge rclk or posedge rrst) begin
    if (rrst)
        dout <= 0;
    else if (lee && (bl < (1<<AW)))
        dout <= mem[gray_to_bin(bl)];
end

endmodule
