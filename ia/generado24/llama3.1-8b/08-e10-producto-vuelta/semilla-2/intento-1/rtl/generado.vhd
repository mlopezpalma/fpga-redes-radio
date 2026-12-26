library IEEE;
use IEEE.STD_LOGIC;
use IEEE.NUMERIC_STD.ALL;

entity producto_vuelta is
    Generic (
        W : positive := 16; -- Ancho de los operandos y resultado
        F : natural := 15   -- Número de bits del redondeo al par
    );
    Port (
        clk : in STD_LOGIC;
        rst : in STD_LOGIC;
        a : in SIGNED (W - 1 downto 0);
        b : in SIGNED (W - 1 downto 0);
        y : out SIGNED (W - 1 downto 0);
        desb : out STD_LOGIC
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
                y <= (a * b)(W - 1 downto F);
                desb <= ((a * b)(F) and (1 << F));
            end if;
        end if;
    end process;
end Behavioral;
