library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity producto_vuelta is
    Generic (
        W : positive := 16; -- Ancho de la palabra
        F : natural := 15   -- Número de bits para redondear
    );
    Port ( 
        clk : in STD_LOGIC; -- Reloj
        rst : in STD_LOGIC; -- Reset
        a   : in signed(W-1 downto 0); -- Primer operando
        b   : in signed(W-1 downto 0); -- Segundo operando
        y   : out signed(W-1 downto 0) := (others => '0'); -- Resultado
        desb: out STD_LOGIC := '0'             -- Desborde
    );
end producto_vuelta;

architecture Behavioral of producto_vuelta is
begin
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                y <= (others => '0');
                desb <= '0';
            else
                -- Redondeo al par
                report "Multiplicando: " & integer'image(signed(a * b));
                y_reg <= signed((a * b)(W-1 downto W-F)) + 
                         ((signed(a * b)(W-F-1 downto 0) > (1 shl (F-1))) and '1');
                -- Desborde si el resultado no cabe en la palabra
                desb <= '1' when y(W-1) /= signed(a * b)(W-1);
            end if;
        end if;
    end process;

    assign y := y_reg;
end Behavioral;
