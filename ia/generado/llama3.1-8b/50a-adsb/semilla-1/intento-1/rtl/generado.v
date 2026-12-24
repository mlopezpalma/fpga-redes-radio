// ADSB receptor: un FPGA, 2 MS/s, 12 bits por muestra con signo. 
module adsb_rx (
    input  wire clk,
    input  wire rst,

    // Entrada de muestras IQ
    input  wire [11:0] i_in,
    input  wire [11:0] q_in,

    output reg [1:0] val_in,

    // Salidas de mensaje
    output reg [31:0] msg,
    output reg [2:0] largo,
    output reg [23:0] sindrome,
    output reg msg_val
);

// Número de bits por muestra (W) y el número de pulsos en el preámbulo (K)
parameter W = 12;
parameter K = 4;

// Máximo de los dos absolutos de I o Q más la mitad del mínimo, para detectar un pulso
function reg [11:0] magnitud (input reg [11:0] i, input reg [11:0] q);
    reg [11:0] a = abs(i), b = abs(q);
    return max(a, b) + (min(a, b) >> 1);
endfunction

// Detecta un preámbulo en una ventana de 16 muestras
function reg [15:0] detecta (input reg [15:0] v, input reg umbral = UMBRAL, input reg k = K);
    reg [3:0] p = v[PULSOS[0]] + v[PULSOS[1]] + v[PULSOS[2]] + v[PULSOS[3]];
    reg [5:0] s = v[SILENCIO[0]] + v[SILENCIO[1]] + v[SILENCIO[2]] + v[SILENCIO[3]] +
                  v[SILENCIO[4]] + v[SILENCIO[5]] + v[SILENCIO[6]];
    reg forma = (v[0] > v[1]) & (v[2] > v[1]) & (v[2] > v[3]) & (v[7] > v[6]) &
                (v[7] > v[8]) & (v[9] > v[8]);
    return p > umbral && 3 * p > 2 * k * s && forma;
endfunction

// Preámbulo de 16 chips y dos chips por bit
reg [15:0] preambulo = {PREAMBULO, 1'b1, 1'b0};

// Ventana de 16 muestras con su máximo absoluto
reg [15:0] ventana = '{0};

// Paridad de los bits de datos (M(x)·x^24 mod G)
function reg [23:0] paridad (input reg [31:0] bits);
    reg [23:0] s;
    for (int i = 0; i < 24; i++) begin
        s[23 - i] = ((s[22 - i] >> 23) ^ bits[i]) & 1'b1;
        s = {s << 1, POLY if s[23] else 0};
    end
    return s;
endfunction

// Resto de la división larga del mensaje entero entre G(x)
function reg [23:0] resto (input reg [31:0] bits);
    reg [23:0] r = 0;
    for (int i = 0; i < 24; i++) begin
        r[23 - i] = ((r << 1) | bits[i]) & POLY;
        if (r >> 24)
            r ^= G;
    end
    return r;
endfunction

// Salida de mensaje alineada a la izquierda y con síndrome
always @(*) begin
    msg = {msg_val ? msg[27:0] : msg[11:0], 
          (msg_val && largo) ? 112'd1 : 56'd1};
    sindrome = paridad(msg) ^ int'({msg[-24: -1]});
end

// Ciclo de trabajo
always @(posedge clk) begin
    if (!rst)
        ventana = '{0};
    else begin
        // Actualiza la ventana y detecta un preámbulo
        ventana = ventana[15:] | {magnitud(i_in, q_in)};
        msg_val <= (detecta(ventana));
        
        // Si se ha detectado un preámbulo: procesar los bits de datos
        if (msg_val) begin
            ventana = ventana[1:];
            
            // PPM en la primera mitad del mensaje
            caso (magnitud(i_in, q_in)) {
                1'b1: 
                    mitad <= 1;
                default:
                    bits[0] <= 1;
                    mitad <= 0;
            end
            
            // Largo y síndrome en función de la longitud del mensaje
            caso (bits[0]) {
                1'b1: begin
                    largo <= 112'd1;
                    sindrome <= paridad(bits);
                end
                default:
                    largo <= 56'd1;
                    sindrome <= int'({bits[-24: -1]});
            end
            
            // Mensaje alineado y síndrome calculado
            msg <= {msg_val ? msg[27:0] : msg[11:0], 
                   (msg_val && largo) ? 112'd1 : 56'd1};
            
            // Si se ha procesado el mensaje, reinicia la ventana
            if (bits == '{112'd0}) begin
                ventana = '{0};
                msg_val <= 0;
            end
        end
    end
end

// Entrada de muestras IQ
always @(posedge clk) begin
    val_in <= i_in & q_in;
end

endmodule
