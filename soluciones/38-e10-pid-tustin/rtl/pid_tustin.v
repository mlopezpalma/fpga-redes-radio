// Ejercicio 33.10: el PID de 38b con el integrador de Tustin (trapecios):
// acc += ki·(e[n] + e[n-1]), con ki = Ki·T/2 en Q(C−F).F.
// u = kp·e + Σ ki·e + D, con e = cons − med y D = derivada de −med filtrada;
// ganancias en Q(C−F).F. Antiwindup (aw = 1): integración condicional y
// límite del integrador en ±UMAX. val sube 5 ciclos después de en;
// en debe llegar con 6 ciclos de separación como mínimo.
module pid_tustin #(
    parameter W    = 16,            // bits de cons, med y u
    parameter C    = 18,            // bits de las ganancias
    parameter F    = 12,            // bits fraccionarios de las ganancias
    parameter FD   = 2,             // filtro de la derivada: α = 2^-FD
    parameter UMAX = 1000,          // límite de la salida
    parameter WA   = 48             // bits del integrador
) (
    input  wire                clk,
    input  wire                rst,
    input  wire                en,          // una muestra nueva
    input  wire                aw,          // antiwindup activo
    input  wire signed [W-1:0] cons, med,
    input  wire signed [C-1:0] kp, ki, kd,
    output reg  signed [W-1:0] u,
    output reg                 sat,         // u está en el límite
    output reg                 val          // u nueva
);
    localparam WP = W + 2 + C;              // bits de un producto
    localparam signed [WA-1:0] L = UMAX <<< F;

    reg  signed [W:0]    e, de, e_ant;
    reg  signed [W-1:0]  med_ant;
    reg  signed [WP-1:0] prod, pt;
    reg  signed [WA-1:0] acc;
    reg  signed [WP:0]   dfil;
    reg                  sat_alto, sat_bajo;
    reg  [4:0]           fase;              // uno caliente: ciclo del cálculo

    // un multiplicador: kp·e, ki·e y kd·de en tres ciclos seguidos
    wire signed [W+1:0] ma = fase[2] ? de : (fase[1] ? e + e_ant : e);
    wire signed [C-1:0] mb = fase[0] ? kp : (fase[1] ? ki : kd);

    // integración condicional: no integra si empujaría más allá del límite
    wire                 para = aw & ((sat_alto & ~e[W] & (e != 0)) | (sat_bajo & e[W]));
    wire signed [WA-1:0] suma = acc + prod;
    wire signed [WA-1:0] acc_n = para ? acc :
                                 (aw & (suma >  L)) ?  L :
                                 (aw & (suma < -L)) ? -L : suma;

    // salida: suma de las tres partes, redondeo y saturación
    wire signed [WA+1:0] v  = pt + acc + dfil;
    wire signed [WA+1:0] vr = (v + (1 <<< (F - 1))) >>> F;

    always @(posedge clk) begin
        if (rst) begin
            e <= 0;  de <= 0;  e_ant <= 0;  med_ant <= 0;  prod <= 0;  pt <= 0;
            acc <= 0;  dfil <= 0;  u <= 0;  fase <= 0;
            sat <= 1'b0;  sat_alto <= 1'b0;  sat_bajo <= 1'b0;  val <= 1'b0;
        end else begin
            fase <= {fase[3:0], en & (fase == 0)};
            val  <= fase[4];
            if (en && fase == 0) begin          // ciclo 0: error y diferencia
                e_ant   <= e;
                e       <= cons - med;
                de      <= med_ant - med;       // derivada de −med
                med_ant <= med;
            end
            if (fase[2:0] != 0)                 // ciclos 1 a 3: productos
                prod <= ma * mb;
            if (fase[1]) pt  <= prod;           // kp·e
            if (fase[2]) acc <= acc_n;          // + ki·e
            if (fase[3])                        // filtro de kd·de
                dfil <= dfil + ((prod - dfil) >>> FD);
            if (fase[4]) begin                  // ciclo 5: salida
                if (vr > UMAX) begin
                    u <= UMAX;   sat_alto <= 1'b1;  sat_bajo <= 1'b0;
                end else if (vr < -UMAX) begin
                    u <= -UMAX;  sat_alto <= 1'b0;  sat_bajo <= 1'b1;
                end else begin
                    u <= vr[W-1:0];  sat_alto <= 1'b0;  sat_bajo <= 1'b0;
                end
                sat <= (vr > UMAX) | (vr < -UMAX);
            end
        end
    end
endmodule
