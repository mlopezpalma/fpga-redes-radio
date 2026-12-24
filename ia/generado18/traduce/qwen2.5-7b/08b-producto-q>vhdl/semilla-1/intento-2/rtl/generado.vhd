library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity producto_q is
    generic (
        W : integer := 16;  -- bits de a, b e y (con signo)
        F : integer := 15   -- bits fraccionarios
    );
    port (
        clk : in std_logic;
        rst : in std_logic;
        a : in signed(W-1 downto 0);
        b : in signed(W-1 downto 0);
        y : out signed(W-1 downto 0)
    );
end entity producto_q;

architecture behavioral of producto_q is
    signal p : signed(2*W-1 downto 0);
    signal mitad : signed(2*W+1 downto 0);
    signal r : signed(2*W+1 downto 0);
    signal q : signed(2*W-F downto 0);
    constant MAX : signed(W-1 downto 0) := to_signed(2**(W-1)-1, W);
    constant MIN : signed(W-1 downto 0) := -MAX;
begin
    -- etapa 1: producto exacto de 2W bits, con 2F fraccionarios (un DSP)
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                p <= (others => '0');
            else
                p <= a * b;
            end if;
        end if;
    end process;

    -- etapa 2: redondeo al par al quitar F bits: suma 2^(F-1) - 1 más el bit que se queda; con empate exacto solo sube si ese bit es 1
    mitad <= (others => '0') after 0 ns when p(F) = '0' else
             to_signed(2**(F-1)-1, F+2) + p after 0 ns;
    r <= p + mitad after 0 ns;
    q <= r(2*W-F downto 0) after 0 ns;

    -- etapa 3: saturación
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                y <= (others => '0');
            elsif q > MAX then
                y <= MAX;
            elsif q < MIN then
                y <= MIN;
            else
                y <= q(W-1 downto 0);
            end if;
        end if;
    end process;

end architecture behavioral;
