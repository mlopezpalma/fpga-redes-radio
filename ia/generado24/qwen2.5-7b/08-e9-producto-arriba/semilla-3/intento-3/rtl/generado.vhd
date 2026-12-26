library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity producto_arriba is
    generic (
        W : positive := 16;
        F : positive := 15
    );
    port (
        clk, rst : in std_logic;
        a, b     : in signed(W-1 downto 0);
        e        : out signed(W-1 downto 0)
    );
end entity producto_arriba;

architecture Behavioral of producto_arriba is

begin
    process(clk, rst)
    variable prod : signed(W+2*F-1 downto 0);
    begin
        if rst = '1' then
            e <= (others => '0');
        elsif rising_edge(clk) then
            prod := resize(a * b, W + 2*F) + (1 << (F - 1));
            e   <= signed(resize(prod(W+2*F-1 downto W+F), W));
        end if;
    end process;

end architecture Behavioral;
