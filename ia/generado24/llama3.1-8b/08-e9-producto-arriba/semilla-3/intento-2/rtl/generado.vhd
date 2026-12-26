library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity producto_arriba is
    Generic (
        W : positive := 16; -- Ancho de los operandos y del resultado.
        F : positive := 15  -- Número de bits del fraccionario.
    );
    Port (
        clk : in STD_LOGIC;
        rst : in STD_LOGIC;
        a   : in SIGNED (W-1 downto 0);
        b   : in SIGNED (W-1 downto 0);
        e   : out SIGNED (W-1 downto 0)
    );
end producto_arriba;

architecture Behavioral of producto_arriba is
    signal y_reg, y_next : SIGNED (W-1 downto 0);
begin

    -- Comportamiento en el estado inicial.
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                e <= (others => '0');
                y_reg <= (others => '0');
            else
                -- Redondeo hacia arriba: sumar 2^(F-1) y desplazar F bits.
                y_next <= (a * b + (1 << to_unsigned(F - 1, 16))) >> to_unsigned(F, 16);
                e <= y_next;
                y_reg <= y_next;
            end if;
        end if;
    end process;

end Behavioral
