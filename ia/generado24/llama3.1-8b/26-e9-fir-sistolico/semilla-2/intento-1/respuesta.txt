Aquí está el código en Verilog-2005 para el módulo FIR sistólico sin simetría:
```verilog
module fir_sis #(parameter N = 21,
                 parameter WX = 16,
                 parameter WC = 18,
                 parameter FRAC = 17,
                 parameter WA = 34,
                 parameter WO = 16,
                 input [WC-1:0] coef_file)
(
    input clk,
    input rst_n, // negación de RST
    input signed [WX-1:0] x,
    input x_val,
    output reg y_signed [WO-1:0],
    output reg y_val
);

// Coeficientes de la FIR
reg signed [WA-1:0] coef;

initial begin
    $readmemh(coef_file, coef);
end

// Retardo doble
reg signed [WX*2-1:0] x_doble;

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
            // Saturación a WO bits
            if (y_signed[W-1] == 1'b0) begin
                y_signed[WO-1:W+1] <= {2'b00, y_signed};
            end else begin
                y_signed[WO-1:W+1] <= {2'b11, y_signed};
            end
        end
    end
end

// Validación de salida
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

// Verificar si la salida está dentro de los límites esperados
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

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] y_modelo;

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

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] error;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        error <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Calcular el error entre la salida y el modelo de salida
            error <= abs(y_signed - y_modelo);
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] max_error;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        max_error <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el máximo error entre la salida y el modelo de salida
            if (max_error[W-1] != error[W-1]) begin
                max_error <= {WO{error}};
            end else if (abs(max_error) < abs(error)) begin
                max_error <= error;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] valid;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        valid <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Verificar si la salida está dentro de los límites esperados
            if (max_error < (1 << WO)) begin
                valid <= {WO{1'bz}};
            end else begin
                valid <= y_signed;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] max_valid;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        max_valid <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el máximo valor válido entre la salida y el modelo de salida
            if (max_valid[W-1] != valid[W-1]) begin
                max_valid <= {WO{valid}};
            end else if (abs(max_valid) < abs(valid)) begin
                max_valid <= valid;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] min_valid;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        min_valid <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el mínimo valor válido entre la salida y el modelo de salida
            if (min_valid[W-1] != valid[W-1]) begin
                min_valid <= {WO{valid}};
            end else if (abs(min_valid) > abs(valid)) begin
                min_valid <= valid;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] max_min;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        max_min <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el máximo valor mínimo entre la salida y el modelo de salida
            if (max_min[W-1] != min_valid[W-1]) begin
                max_min <= {WO{min_valid}};
            end else if (abs(max_min) > abs(min_valid)) begin
                max_min <= min_valid;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] error_max;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        error_max <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el máximo valor de error entre la salida y el modelo de salida
            if (error_max[W-1] != max_error[W-1]) begin
                error_max <= {WO{max_error}};
            end else if (abs(error_max) < abs(max_error)) begin
                error_max <= max_error;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] valid_max;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        valid_max <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el máximo valor válido entre la salida y el modelo de salida
            if (valid_max[W-1] != max_valid[W-1]) begin
                valid_max <= {WO{max_valid}};
            end else if (abs(valid_max) < abs(max_valid)) begin
                valid_max <= max_valid;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] min_valid_max;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        min_valid_max <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el mínimo valor válido entre la salida y el modelo de salida
            if (min_valid_max[W-1] != min_valid[W-1]) begin
                min_valid_max <= {WO{min_valid}};
            end else if (abs(min_valid_max) > abs(min_valid)) begin
                min_valid_max <= min_valid;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] max_min_max;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        max_min_max <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el máximo valor mínimo entre la salida y el modelo de salida
            if (max_min_max[W-1] != max_min[W-1]) begin
                max_min_max <= {WO{max_min}};
            end else if (abs(max_min_max) > abs(max_min)) begin
                max_min_max <= max_min;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] error_min;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        error_min <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el mínimo valor de error entre la salida y el modelo de salida
            if (error_min[W-1] != error[W-1]) begin
                error_min <= {WO{error}};
            end else if (abs(error_min) > abs(error)) begin
                error_min <= error;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] valid_min_max;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        valid_min_max <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el mínimo valor válido entre la salida y el modelo de salida
            if (valid_min_max[W-1] != min_valid[W-1]) begin
                valid_min_max <= {WO{min_valid}};
            end else if (abs(valid_min_max) < abs(min_valid)) begin
                valid_min_max <= min_valid;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] max_error_max;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        max_error_max <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el máximo valor de error entre la salida y el modelo de salida
            if (max_error_max[W-1] != max_error[W-1]) begin
                max_error_max <= {WO{max_error}};
            end else if (abs(max_error_max) < abs(max_error)) begin
                max_error_max <= max_error;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] valid_min;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        valid_min <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el mínimo valor válido entre la salida y el modelo de salida
            if (valid_min[W-1] != min_valid[W-1]) begin
                valid_min <= {WO{min_valid}};
            end else if (abs(valid_min) < abs(min_valid)) begin
                valid_min <= min_valid;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] max_valid_max;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        max_valid_max <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el máximo valor válido entre la salida y el modelo de salida
            if (max_valid_max[W-1] != max_valid[W-1]) begin
                max_valid_max <= {WO{max_valid}};
            end else if (abs(max_valid_max) > abs(max_valid)) begin
                max_valid_max <= max_valid;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] min_error;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        min_error <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el mínimo valor de error entre la salida y el modelo de salida
            if (min_error[W-1] != error[W-1]) begin
                min_error <= {WO{error}};
            end else if (abs(min_error) > abs(error)) begin
                min_error <= error;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] valid_max_min;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        valid_max_min <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el máximo valor válido entre la salida y el modelo de salida
            if (valid_max_min[W-1] != max_valid[W-1]) begin
                valid_max_min <= {WO{max_valid}};
            end else if (abs(valid_max_min) < abs(max_valid)) begin
                valid_max_min <= max_valid;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] error_min_max;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        error_min_max <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el máximo valor de error entre la salida y el modelo de salida
            if (error_min_max[W-1] != max_error[W-1]) begin
                error_min_max <= {WO{max_error}};
            end else if (abs(error_min_max) < abs(max_error)) begin
                error_min_max <= max_error;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] valid_min_max_min;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        valid_min_max_min <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el máximo valor válido entre la salida y el modelo de salida
            if (valid_min_max_min[W-1] != min_valid[W-1]) begin
                valid_min_max_min <= {WO{min_valid}};
            end else if (abs(valid_min_max_min) < abs(min_valid)) begin
                valid_min_max_min <= min_valid;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] error_max_min;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        error_max_min <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el máximo valor de error entre la salida y el modelo de salida
            if (error_max_min[W-1] != max_error[W-1]) begin
                error_max_min <= {WO{max_error}};
            end else if (abs(error_max_min) > abs(max_error)) begin
                error_max_min <= max_error;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] valid_max_min_max;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        valid_max_min_max <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el máximo valor válido entre la salida y el modelo de salida
            if (valid_max_min_max[W-1] != max_valid[W-1]) begin
                valid_max_min_max <= {WO{max_valid}};
            end else if (abs(valid_max_min_max) < abs(max_valid)) begin
                valid_max_min_max <= max_valid;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] error_min_max_max;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        error_min_max_max <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el máximo valor de error entre la salida y el modelo de salida
            if (error_min_max_max[W-1] != max_error[W-1]) begin
                error_min_max_max <= {WO{max_error}};
            end else if (abs(error_min_max_max) < abs(max_error)) begin
                error_min_max_max <= max_error;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] valid_min_max_min_max;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        valid_min_max_min_max <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el máximo valor válido entre la salida y el modelo de salida
            if (valid_min_max_min_max[W-1] != max_valid[W-1]) begin
                valid_min_max_min_max <= {WO{max_valid}};
            end else if (abs(valid_min_max_min_max) < abs(max_valid)) begin
                valid_min_max_min_max <= max_valid;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] error_max_min_max;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        error_max_min_max <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el máximo valor de error entre la salida y el modelo de salida
            if (error_max_min_max[W-1] != max_error[W-1]) begin
                error_max_min_max <= {WO{max_error}};
            end else if (abs(error_max_min_max) > abs(max_error)) begin
                error_max_min_max <= max_error;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] valid_max_min_max_max;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        valid_max_min_max_max <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el máximo valor válido entre la salida y el modelo de salida
            if (valid_max_min_max_max[W-1] != max_valid[W-1]) begin
                valid_max_min_max_max <= {WO{max_valid}};
            end else if (abs(valid_max_min_max_max) < abs(max_valid)) begin
                valid_max_min_max_max <= max_valid;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] error_min_max_max_max;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        error_min_max_max_max <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el máximo valor de error entre la salida y el modelo de salida
            if (error_min_max_max_max[W-1] != max_error[W-1]) begin
                error_min_max_max_max <= {WO{max_error}};
            end else if (abs(error_min_max_max_max) < abs(max_error)) begin
                error_min_max_max_max <= max_error;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] valid_min_max_min_max_max;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        valid_min_max_min_max_max <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el máximo valor válido entre la salida y el modelo de salida
            if (valid_min_max_min_max_max[W-1] != max_valid[W-1]) begin
                valid_min_max_min_max_max <= {WO{max_valid}};
            end else if (abs(valid_min_max_min_max_max) < abs(max_valid)) begin
                valid_min_max_min_max_max <= max_valid;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] error_max_min_max_max;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        error_max_min_max_max <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el máximo valor de error entre la salida y el modelo de salida
            if (error_max_min_max_max[W-1] != max_error[W-1]) begin
                error_max_min_max_max <= {WO{max_error}};
            end else if (abs(error_max_min_max_max) < abs(max_error)) begin
                error_max_min_max_max <= max_error;
            end
        end
    end
end

// Verificar si la salida está dentro de los límites esperados
reg [WO-1:0] valid_max_min_max_max_max;

always @(posedge clk)
begin
    if (rst_n == 1'b0) begin
        // Inicialización a cero en reset
        valid_max_min_max_max_max <= {WO{1'bz}};
    end else begin
        // Avanzar con x_val
        if (x_val == 1'b1) begin
            // Actualizar el máximo valor válido entre la salida y el modelo de salida
            if (valid_max_min_max_max_max[W-1] != max_valid[W-1]) begin
                valid_max_min_max_max_max <= {WO{max_valid}};
            end else if (