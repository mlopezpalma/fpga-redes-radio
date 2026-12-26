module fir_sis #(parameter N = 21,
                 parameter WX = 16,
                 parameter WC = 18,
                 parameter FRAC = 17,
                 parameter WA = 34,
                 parameter WO = 16)
(
    input clk,
    input rst_n, // negación de RST
    input signed [WX-1:0] x,
    input x_val,
    output reg y_signed [WO-1:0],
    output reg y_val
);

reg signed [WA-1:0] coef;
reg signed [WX*2-1:0] x_doble;

initial begin
    $readmemh(coef_file, coef);
end

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        y_signed <= {WO{1'bz}};
        y_val <= 1'b0;
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            x_doble[WX*2-1:0] <= {x, x};
            // Suma parcial por toma
            y_signed <= y_signed + coef * x_doble;
            // Redondeo al más cercano
            y_signed <= (y_signed + (1 << FRAC)) >> FRAC;
        end
    end
end

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        y_val <= 1'b0;
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            y_val <= 1'b1;
        end
    end
end

// Modelo de salida
reg signed [WO-1:0] y_modelo;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        y_modelo <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el modelo de salida
            y_modelo <= fir(banco[N-1:N+2], coef);
        end
    end
end

// Error entre la salida y el modelo de salida
reg signed [WO-1:0] error;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        error <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el error entre la salida y el modelo de salida
            error <= abs(y_signed - y_modelo);
        end
    end
end

// Máximo valor absoluto de la salida
reg signed [WO-1:0] max_y;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        max_y <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar máximo valor absoluto de la salida
            if (max_y[W-1] != y_signed[W-1]) begin
                max_y <= {WO{y_signed}};
            end else if (abs(max_y) < abs(y_signed)) begin
                max_y <= y_signed;
            end
        end
    end
end

// Banco de soluciones
reg [N+2:0] banco;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        banco <= {N+2{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el banco de soluciones
            banco[0] <= y_signed;
            for (int i = N-1; i >= 0; i--) begin
                banco[i+1] <= banco[i];
            end
        end
    end
end

// Función FIR
function signed [WO-1:0] fir;
input signed [WA-1:0] coef;
input reg signed [WX*2-1:0] x_doble;
begin
    fir = {WO{0}};
    for (int i = 0; i < N; i++) begin
        fir <= fir + coef[i] * x_doble[i];
    end
end
endfunction

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        y_modelo <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el modelo de salida
            y_modelo <= fir(banco[N-1:N+2], coef);
        end
    end
end

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        error <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el error entre la salida y el modelo de salida
            error <= abs(y_signed - y_modelo);
        end
    end
end

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        max_y <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar máximo valor absoluto de la salida
            if (max_y[W-1] != y_signed[W-1]) begin
                max_y <= {WO{y_signed}};
            end else if (abs(max_y) < abs(y_signed)) begin
                max_y <= y_signed;
            end
        end
    end
end

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        banco <= {N+2{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el banco de soluciones
            banco[0] <= y_signed;
            for (int i = N-1; i >= 0; i--) begin
                banco[i+1] <= banco[i];
            end
        end
    end
end

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        y_modelo <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el modelo de salida
            y_modelo <= fir(banco[N-1:N+2], coef);
        end
    end
end

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        error <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el error entre la salida y el modelo de salida
            error <= abs(y_signed - y_modelo);
        end
    end
end

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        max_y <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar máximo valor absoluto de la salida
            if (max_y[W-1] != y_signed[W-1]) begin
                max_y <= {WO{y_signed}};
            end else if (abs(max_y) < abs(y_signed)) begin
                max_y <= y_signed;
            end
        end
    end
end

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        banco <= {N+2{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el banco de soluciones
            banco[0] <= y_signed;
            for (int i = N-1; i >= 0; i--) begin
                banco[i+1] <= banco[i];
            end
        end
    end
end

endmodule
